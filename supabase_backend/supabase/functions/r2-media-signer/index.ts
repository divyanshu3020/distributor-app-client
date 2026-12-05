// Supabase Edge Function: r2-media-signer
// Description: Issues short-lived AWS SigV4 Presigned PUT URLs with size/MIME checks & per-user throttling,
// verifies DB pointer update before deleting replaced images, and supports orphan cleanup reconciliation.

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const MAX_FILE_SIZE_BYTES = 2 * 1024 * 1024; // 2 MB hard cap
const RATE_LIMIT_MAX_REQUESTS = 15;
const RATE_LIMIT_WINDOW_MINUTES = 10;

interface SignerRequest {
  action: "presign_put" | "confirm_replace" | "delete_object" | "reconcile_orphans";
  productId?: string;
  fileName?: string;
  contentType?: string;
  fileSizeBytes?: number;
  objectKey?: string;
  oldPublicUrl?: string;
}

const encoder = new TextEncoder();

async function hmacSha256(key: ArrayBuffer | Uint8Array, data: string): Promise<Uint8Array> {
  const cryptoKey = await crypto.subtle.importKey(
    "raw",
    key,
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", cryptoKey, encoder.encode(data));
  return new Uint8Array(sig);
}

async function sha256Hex(data: string): Promise<string> {
  const hashBuffer = await crypto.subtle.digest("SHA-256", encoder.encode(data));
  return Array.from(new Uint8Array(hashBuffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function toHex(bytes: Uint8Array): string {
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function encodeRfc3986(str: string): string {
  return encodeURIComponent(str).replace(/[!'()*]/g, (c) =>
    "%" + c.charCodeAt(0).toString(16).toUpperCase()
  );
}

async function getSigningKey(
  secretKey: string,
  dateStamp: string,
  region: string,
  service: string,
): Promise<Uint8Array> {
  const kDate = await hmacSha256(encoder.encode("AWS4" + secretKey), dateStamp);
  const kRegion = await hmacSha256(kDate, region);
  const kService = await hmacSha256(kRegion, service);
  return await hmacSha256(kService, "aws4_request");
}

async function createPresignedPutUrl(params: {
  accountId: string;
  accessKeyId: string;
  secretAccessKey: string;
  bucket: string;
  objectKey: string;
  contentType: string;
  expiresSeconds?: number;
}): Promise<string> {
  const {
    accountId,
    accessKeyId,
    secretAccessKey,
    bucket,
    objectKey,
    contentType,
    expiresSeconds = 120,
  } = params;

  const region = "auto";
  const service = "s3";
  const host = `${accountId}.r2.cloudflarestorage.com`;
  const now = new Date();
  const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, "");
  const dateStamp = amzDate.slice(0, 8);
  const credentialScope = `${dateStamp}/${region}/${service}/aws4_request`;

  const canonicalUri = `/${encodeRfc3986(bucket)}/${objectKey.split("/").map(encodeRfc3986).join("/")}`;

  const queryParams: Record<string, string> = {
    "X-Amz-Algorithm": "AWS4-HMAC-SHA256",
    "X-Amz-Credential": `${accessKeyId}/${credentialScope}`,
    "X-Amz-Date": amzDate,
    "X-Amz-Expires": String(expiresSeconds),
    "X-Amz-SignedHeaders": "content-type;host",
  };

  const canonicalQueryString = Object.keys(queryParams)
    .sort()
    .map((k) => `${encodeRfc3986(k)}=${encodeRfc3986(queryParams[k])}`)
    .join("&");

  const canonicalHeaders = `content-type:${contentType}\nhost:${host}\n`;
  const signedHeaders = "content-type;host";
  const payloadHash = "UNSIGNED-PAYLOAD";

  const canonicalRequest = [
    "PUT",
    canonicalUri,
    canonicalQueryString,
    canonicalHeaders,
    signedHeaders,
    payloadHash,
  ].join("\n");

  const stringToSign = [
    "AWS4-HMAC-SHA256",
    amzDate,
    credentialScope,
    await sha256Hex(canonicalRequest),
  ].join("\n");

  const signingKey = await getSigningKey(secretAccessKey, dateStamp, region, service);
  const signature = toHex(await hmacSha256(signingKey, stringToSign));

  return `https://${host}${canonicalUri}?${canonicalQueryString}&X-Amz-Signature=${signature}`;
}

async function signedR2Request(params: {
  method: "DELETE" | "GET";
  accountId: string;
  accessKeyId: string;
  secretAccessKey: string;
  bucket: string;
  objectKey?: string;
  queryString?: string;
}): Promise<Response> {
  const {
    method,
    accountId,
    accessKeyId,
    secretAccessKey,
    bucket,
    objectKey = "",
    queryString = "",
  } = params;
  const region = "auto";
  const service = "s3";
  const host = `${accountId}.r2.cloudflarestorage.com`;
  const now = new Date();
  const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, "");
  const dateStamp = amzDate.slice(0, 8);
  const credentialScope = `${dateStamp}/${region}/${service}/aws4_request`;
  const keyPath = objectKey ? `/${objectKey.split("/").map(encodeRfc3986).join("/")}` : "";
  const canonicalUri = `/${encodeRfc3986(bucket)}${keyPath}`;
  const payloadHash = await sha256Hex("");

  const canonicalHeaders = `host:${host}\nx-amz-content-sha256:${payloadHash}\nx-amz-date:${amzDate}\n`;
  const signedHeaders = "host;x-amz-content-sha256;x-amz-date";

  const canonicalRequest = [
    method,
    canonicalUri,
    queryString,
    canonicalHeaders,
    signedHeaders,
    payloadHash,
  ].join("\n");

  const stringToSign = [
    "AWS4-HMAC-SHA256",
    amzDate,
    credentialScope,
    await sha256Hex(canonicalRequest),
  ].join("\n");

  const signingKey = await getSigningKey(secretAccessKey, dateStamp, region, service);
  const signature = toHex(await hmacSha256(signingKey, stringToSign));
  const authorization =
    `AWS4-HMAC-SHA256 Credential=${accessKeyId}/${credentialScope}, SignedHeaders=${signedHeaders}, Signature=${signature}`;

  const url = `https://${host}${canonicalUri}${queryString ? `?${queryString}` : ""}`;
  return await fetch(url, {
    method,
    headers: {
      Host: host,
      "x-amz-date": amzDate,
      "x-amz-content-sha256": payloadHash,
      Authorization: authorization,
    },
  });
}

async function deleteR2Object(params: {
  accountId: string;
  accessKeyId: string;
  secretAccessKey: string;
  bucket: string;
  objectKey: string;
}): Promise<boolean> {
  const res = await signedR2Request({ method: "DELETE", ...params });
  return res.ok || res.status === 404;
}

function extractProductKey(r2PublicUrl: string, rawUrlOrKey?: string): string | null {
  if (!rawUrlOrKey) return null;
  let key = rawUrlOrKey.trim();
  if (key.startsWith(r2PublicUrl + "/")) {
    key = key.slice(r2PublicUrl.length + 1);
  }
  if (!key.startsWith("products/") || key.includes("..")) return null;
  return key;
}

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    const r2AccountId = (Deno.env.get("R2_ACCOUNT_ID") ?? "").trim();
    const r2AccessKeyId = (Deno.env.get("R2_ACCESS_KEY_ID") ?? "").trim();
    const r2SecretAccessKey = (Deno.env.get("R2_SECRET_ACCESS_KEY") ?? "").trim();
    const r2BucketName = (Deno.env.get("R2_BUCKET_NAME") ?? "bhagwati-media").trim();
    const r2PublicUrl = (Deno.env.get("R2_PUBLIC_URL") ?? "").trim().replace(/\/+$/, "");

    if (!r2AccountId || !r2AccessKeyId || !r2SecretAccessKey || !r2PublicUrl) {
      return new Response(
        JSON.stringify({ error: "R2_NOT_CONFIGURED" }),
        { status: 503, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "UNAUTHORIZED" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(supabaseUrl, supabaseServiceKey);
    const userClient = createClient(supabaseUrl, authHeader.replace("Bearer ", ""), {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: authError } = await userClient.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "UNAUTHORIZED" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: profile } = await supabase
      .from("profiles")
      .select("role")
      .eq("id", user.id)
      .single();

    const role = profile?.role ?? "distributor";
    if (role !== "super_admin" && role !== "staff") {
      return new Response(
        JSON.stringify({ error: "FORBIDDEN_ROLE" }),
        { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const body: SignerRequest = await req.json();

    // 1. PRESIGN PUT (Does NOT delete old image yet — upload & DB save must succeed first!)
    if (body.action === "presign_put") {
      // Rate-limit per user via DB window
      const windowCutoff = new Date(Date.now() - RATE_LIMIT_WINDOW_MINUTES * 60 * 1000).toISOString();
      const { count: recentCount } = await supabase
        .from("media_upload_requests")
        .select("id", { count: "exact", head: true })
        .eq("user_id", user.id)
        .gte("created_at", windowCutoff);

      if ((recentCount ?? 0) >= RATE_LIMIT_MAX_REQUESTS) {
        return new Response(
          JSON.stringify({ error: "RATE_LIMITED" }),
          { status: 429, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      // Enforce verified MIME type
      const contentType = (body.contentType ?? "").toLowerCase();
      const allowedTypes = new Set(["image/jpeg", "image/png", "image/webp"]);
      if (!allowedTypes.has(contentType)) {
        return new Response(
          JSON.stringify({ error: "INVALID_MIME_TYPE" }),
          { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      // Enforce 2 MB size cap
      const fileSize = Number(body.fileSizeBytes ?? 0);
      if (!Number.isFinite(fileSize) || fileSize <= 0 || fileSize > MAX_FILE_SIZE_BYTES) {
        return new Response(
          JSON.stringify({ error: "FILE_TOO_LARGE", maxBytes: MAX_FILE_SIZE_BYTES }),
          { status: 413, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const productId = (body.productId ?? "misc").replace(/[^a-zA-Z0-9_-]/g, "");
      const ext = contentType === "image/png" ? "png" : contentType === "image/webp" ? "webp" : "jpg";
      const objectKey = `products/${productId}/${Date.now()}.${ext}`;

      const uploadUrl = await createPresignedPutUrl({
        accountId: r2AccountId,
        accessKeyId: r2AccessKeyId,
        secretAccessKey: r2SecretAccessKey,
        bucket: r2BucketName,
        objectKey,
        contentType,
        expiresSeconds: 120,
      });

      // Record request for rate-limit window (best-effort)
      await supabase.from("media_upload_requests").insert({
        user_id: user.id,
        product_id: productId,
      });

      return new Response(
        JSON.stringify({
          uploadUrl,
          publicUrl: `${r2PublicUrl}/${objectKey}`,
          objectKey,
          expiresInSeconds: 120,
        }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // 2. CONFIRM REPLACE (Called AFTER DB products.image_url is saved — Staff & Admin safe!)
    if (body.action === "confirm_replace") {
      const oldKey = extractProductKey(r2PublicUrl, body.oldPublicUrl);
      if (!oldKey || !body.productId) {
        return new Response(JSON.stringify({ deleted: false, reason: "NO_OLD_KEY" }), {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      // Verify Postgres products.image_url no longer references oldPublicUrl before deleting!
      const { data: prodRow } = await supabase
        .from("products")
        .select("image_url")
        .eq("id", body.productId)
        .maybeSingle();

      if (prodRow && prodRow.image_url === body.oldPublicUrl) {
        return new Response(
          JSON.stringify({ error: "IMAGE_STILL_ACTIVE_IN_DB" }),
          { status: 409, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      const deleted = await deleteR2Object({
        accountId: r2AccountId,
        accessKeyId: r2AccessKeyId,
        secretAccessKey: r2SecretAccessKey,
        bucket: r2BucketName,
        objectKey: oldKey,
      });

      return new Response(JSON.stringify({ deleted }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 3. DELETE OBJECT (Super Admin Only — used when deleting an entire product)
    if (body.action === "delete_object") {
      if (role !== "super_admin") {
        return new Response(JSON.stringify({ error: "FORBIDDEN_DELETE" }), {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const keyToDelete = extractProductKey(r2PublicUrl, body.objectKey ?? body.oldPublicUrl);
      if (!keyToDelete) {
        return new Response(JSON.stringify({ error: "INVALID_OBJECT_KEY" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const deleted = await deleteR2Object({
        accountId: r2AccountId,
        accessKeyId: r2AccessKeyId,
        secretAccessKey: r2SecretAccessKey,
        bucket: r2BucketName,
        objectKey: keyToDelete,
      });

      return new Response(JSON.stringify({ deleted }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 4. RECONCILE ORPHANS (Super Admin Only — cleans unreferenced objects older than 1 hour)
    if (body.action === "reconcile_orphans") {
      if (role !== "super_admin") {
        return new Response(JSON.stringify({ error: "FORBIDDEN_RECONCILE" }), {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const listRes = await signedR2Request({
        method: "GET",
        accountId: r2AccountId,
        accessKeyId: r2AccessKeyId,
        secretAccessKey: r2SecretAccessKey,
        bucket: r2BucketName,
        queryString: "list-type=2&prefix=products%2F",
      });

      if (!listRes.ok) {
        return new Response(JSON.stringify({ error: "RECONCILE_LIST_FAILED" }), {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const xml = await listRes.text();
      const contentsMatches = [...xml.matchAll(/<Contents>([\s\S]*?)<\/Contents>/g)];
      const { data: activeProducts } = await supabase.from("products").select("image_url");
      const activeKeys = new Set(
        (activeProducts ?? [])
          .map((p) => extractProductKey(r2PublicUrl, p.image_url))
          .filter((k): k is string => Boolean(k)),
      );

      const oneHourAgo = Date.now() - 60 * 60 * 1000;
      let removedCount = 0;

      for (const block of contentsMatches) {
        const keyMatch = block[1].match(/<Key>(.*?)<\/Key>/);
        const modMatch = block[1].match(/<LastModified>(.*?)<\/LastModified>/);
        const key = keyMatch?.[1];
        const modifiedMs = modMatch?.[1] ? Date.parse(modMatch[1]) : Date.now();
        if (key && key.startsWith("products/") && !activeKeys.has(key) && modifiedMs < oneHourAgo) {
          const ok = await deleteR2Object({
            accountId: r2AccountId,
            accessKeyId: r2AccessKeyId,
            secretAccessKey: r2SecretAccessKey,
            bucket: r2BucketName,
            objectKey: key,
          });
          if (ok) removedCount++;
        }
      }

      return new Response(JSON.stringify({ reconciled: true, removedCount }), {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ error: "INVALID_ACTION" }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
