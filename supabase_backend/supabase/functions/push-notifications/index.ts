// Supabase Edge Function: push-notifications
// Description: Sends targeted order lifecycle stage updates (confirmed, in_production, packing, loading, dispatched, delivered)
// and admin reorder nudges to specific users or distributors with strict JWT + RBAC checks.

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface PushNotificationPayload {
  type: "stage_update" | "reorder_nudge" | "announcement" | "manual";
  userId?: string;
  orderId?: string;
  orderNumber?: string;
  stage?: string;
  driverName?: string;
  driverPhone?: string;
  vehicleNumber?: string;
  vehicleTier?: string;
  customTitle?: string;
  customBody?: string;
  productName?: string;
}

const CATCHY_REORDER_MESSAGES = [
  {
    title: "⚡ Stock Running Thin?",
    body: "Distributors in your area just booked 400+ packages of 20L Heavy Buckets. Reorder now to skip the production wait!",
  },
  {
    title: "📦 Don't Let Your Warehouse Run Dry!",
    body: "Construction season is peaking! Book your batch of 18\" and 22\" Heavy Tubs before machine slots fill up.",
  },
  {
    title: "🔥 Top Seller Alert: Deluxe Stools",
    body: "Household stools are moving fast. Book your next batch today!",
  },
  {
    title: "🚚 Freight Priority Available",
    body: "Book your bulk crate order today and get priority Truck allocation for guaranteed dispatch.",
  },
];

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const fcmProjectId = Deno.env.get("FCM_PROJECT_ID") ?? "";

    if (!supabaseUrl || !supabaseServiceKey) {
      return new Response(JSON.stringify({ error: "SERVER_MISCONFIGURED" }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "UNAUTHORIZED" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const token = authHeader.replace(/^Bearer\s+/i, "").trim();
    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    const { data: { user }, error: authError } = await supabase.auth.getUser(token);
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "UNAUTHORIZED" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: callerProfile } = await supabase
      .from("profiles")
      .select("role")
      .eq("id", user.id)
      .single();

    const callerRole = callerProfile?.role ?? "distributor";
    const payload = (await req.json()) as PushNotificationPayload;

    // RBAC guard: Distributors can only send an order confirmation notification for themselves;
    // Staff and Super Admin can send stage updates / broadcasts.
    if (callerRole !== "super_admin" && callerRole !== "staff") {
      const isSelfConfirm =
        payload.type === "stage_update" &&
        payload.stage === "confirmed" &&
        payload.userId === user.id;

      if (!isSelfConfirm) {
        return new Response(JSON.stringify({ error: "FORBIDDEN" }), {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    const orderRef = payload.orderNumber || "Ref";
    let title = payload.customTitle || "Bhagwati Plastics Update";
    let body = payload.customBody || "You have a new operational update.";
    let notificationType = "order_update";

    if (payload.type === "stage_update" && payload.stage) {
      switch (payload.stage) {
        case "confirmed":
          title = `✅ Order Confirmed (#${orderRef})`;
          body = `Order #${orderRef} has been confirmed and queued for factory processing.`;
          break;
        case "in_production":
          title = `⚙️ In Production (#${orderRef})`;
          body = `Your order #${orderRef} has moved to factory molding & production.`;
          break;
        case "packing":
          title = `📦 Packing Started (#${orderRef})`;
          body = `Order #${orderRef} has passed quality checks and is now being packed.`;
          break;
        case "loading":
          title = `⏳ Loading Onto Vehicle (#${orderRef})`;
          body = `Order #${orderRef} is being loaded onto ${payload.vehicleTier || "the assigned vehicle"}.`;
          break;
        case "dispatched":
          title = `🚚 Order Dispatched (#${orderRef})`;
          body = `Order #${orderRef} is on the way! Vehicle: ${payload.vehicleNumber || "Assigned"} • Driver: ${payload.driverName || "Assigned"} (${payload.driverPhone || "N/A"}).`;
          notificationType = "dispatch_alert";
          break;
        case "out_for_delivery":
          title = `📍 Driver Arrived (#${orderRef})`;
          body = `Driver arrived for Order #${orderRef}. Open Orders -> Delivery OTP Handshake to verify.`;
          notificationType = "arrival_alert";
          break;
        case "delivered":
          title = `🎉 Order Delivered (#${orderRef})`;
          body = `Order #${orderRef} verified via OTP and moved to Order History.`;
          break;
      }
    } else if (payload.type === "reorder_nudge") {
      const randomNudge = CATCHY_REORDER_MESSAGES[Math.floor(Math.random() * CATCHY_REORDER_MESSAGES.length)];
      title = payload.customTitle || randomNudge.title;
      body = payload.customBody || (payload.productName ? `Running low on ${payload.productName}? Book your next batch today!` : randomNudge.body);
      notificationType = "reorder_reminder";
    } else if (payload.type === "announcement") {
      notificationType = "announcement";
    }

    // Target recipients: stage updates MUST go only to the specified order owner!
    let targetUserIds: string[] = [];
    if (payload.userId) {
      targetUserIds = [payload.userId];
    } else if (payload.type === "stage_update" && payload.orderId) {
      const { data: orderRow } = await supabase
        .from("orders")
        .select("distributor_id")
        .eq("id", payload.orderId)
        .single();
      if (orderRow?.distributor_id) {
        targetUserIds = [String(orderRow.distributor_id)];
      }
    } else if (payload.type !== "stage_update") {
      const { data: distributors } = await supabase
        .from("profiles")
        .select("id")
        .eq("role", "distributor");
      targetUserIds = (distributors || []).map((d: { id: string }) => d.id);
    }

    const notificationsToInsert = targetUserIds.map((uid: string) => ({
      user_id: uid,
      title: title,
      body: body,
      type: notificationType,
      metadata: {
        orderId: payload.orderId,
        orderNumber: payload.orderNumber,
        stage: payload.stage,
      },
    }));

    if (notificationsToInsert.length > 0) {
      const { error: insertError } = await supabase.from("notifications").insert(notificationsToInsert);
      if (insertError) {
        throw new Error(insertError.message);
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        dispatchedCount: targetUserIds.length,
        notification: { title, body, type: notificationType },
        fcmConfigured: Boolean(fcmProjectId && fcmProjectId !== "your-firebase-project-id"),
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    return new Response(JSON.stringify({ error: message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});