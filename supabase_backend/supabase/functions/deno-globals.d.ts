// Editor-only ambient type declarations for VS Code's standard TypeScript server
// when the Deno extension is not active. Safe for `supabase functions deploy`.

declare namespace Deno {
  export const env: {
    get(key: string): string | undefined;
  };
}

declare module "https://deno.land/std@0.177.0/http/server.ts" {
  export function serve(
    handler: (req: Request) => Response | Promise<Response>,
  ): void;
}

declare module "https://deno.land/std@0.177.0/crypto/mod.ts" {
  export const crypto: Crypto;
}

declare module "https://esm.sh/@supabase/supabase-js@2.39.0" {
  // deno-lint-ignore no-explicit-any
  export function createClient(
    supabaseUrl: string,
    supabaseKey: string,
    options?: Record<string, unknown>,
  ): any;
}
