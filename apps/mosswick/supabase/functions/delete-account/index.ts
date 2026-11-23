// Deletes the calling player's account (Google Play requires an in-app way).
// The player's own access token proves who they are; the service role, which
// only exists here on the server, deletes the auth user, and their save and
// profile rows go with it (on delete cascade).
//
// Deploy: supabase functions deploy delete-account
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Use POST." }), { status: 405 });
  }
  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) {
    return new Response(JSON.stringify({ error: "Sign in first." }), { status: 401 });
  }
  const url = Deno.env.get("SUPABASE_URL")!;
  const asPlayer = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: auth } },
  });
  const { data, error } = await asPlayer.auth.getUser();
  if (error || !data.user) {
    return new Response(JSON.stringify({ error: "Please sign in again." }), { status: 401 });
  }
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const removed = await admin.auth.admin.deleteUser(data.user.id);
  if (removed.error) {
    return new Response(JSON.stringify({ error: "Could not delete the account. Try again later." }), { status: 500 });
  }
  return new Response(JSON.stringify({ deleted: true }), {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
