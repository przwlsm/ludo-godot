// Deletes the calling player's account (Google Play requires an in-app way,
// and a web way: site/delete-account.html). The player's own access token
// proves who they are; the service role, which only exists here on the
// server, deletes the auth user, and their rows go with it (on delete
// cascade).
//
// Browsers may call it from the Mosswick site, so it answers CORS. Any
// origin is fine: the token rides in the Authorization header, which a
// browser never adds by itself, so another site can't delete anyone.
//
// Deploy: npx supabase functions deploy delete-account --use-api
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Max-Age": "86400",
};

function reply(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS });
  }
  if (req.method !== "POST") {
    return reply({ error: "Use POST." }, 405);
  }
  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) {
    return reply({ error: "Sign in first." }, 401);
  }
  const url = Deno.env.get("SUPABASE_URL")!;
  const asPlayer = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: auth } },
  });
  const { data, error } = await asPlayer.auth.getUser();
  if (error || !data.user) {
    return reply({ error: "Please sign in again." }, 401);
  }
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const removed = await admin.auth.admin.deleteUser(data.user.id);
  if (removed.error) {
    return reply({ error: "Could not delete the account. Try again later." }, 500);
  }
  return reply({ deleted: true }, 200);
});
