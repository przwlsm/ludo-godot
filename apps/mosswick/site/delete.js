// Account deletion without the game: prove the email with a 6-digit code
// (Supabase Auth), then ask the delete-account function to delete it. The
// login only ever lives in this page's memory.
(function () {
  "use strict";

  const server = window.MOSSWICK || {};
  const $ = (id) => document.getElementById(id);
  const steps = ["step-email", "step-code", "step-confirm", "step-done"];
  let email = "";
  let token = "";

  function show(step) {
    for (const id of steps) $(id).hidden = id !== step;
    const field = $(step).querySelector("input, button");
    if (field) field.focus();
  }

  function say(text, tone) {
    const status = $("status");
    status.textContent = text;
    status.className = "status" + (tone ? " " + tone : "");
  }

  function busy(on) {
    for (const button of document.querySelectorAll("button")) button.disabled = on;
  }

  function isEmail(text) {
    const at = text.indexOf("@");
    return text.length <= 254 && at > 0 && at === text.lastIndexOf("@")
      && text.indexOf(".", at) > at + 1 && !text.endsWith(".") && !/\s/.test(text);
  }

  async function post(path, body, bearer) {
    const headers = { "apikey": server.anonKey, "Content-Type": "application/json" };
    if (bearer) headers["Authorization"] = "Bearer " + bearer;
    try {
      const response = await fetch(server.url + path, {
        method: "POST",
        headers,
        body: JSON.stringify(body || {}),
        credentials: "omit",
        cache: "no-store",
      });
      let data = null;
      try { data = await response.json(); } catch (_) { data = null; }
      return { status: response.status, data };
    } catch (_) {
      return { status: 0, data: null };
    }
  }

  function trouble(status) {
    if (status === 429) return "Too many tries. Please wait a few minutes and try again.";
    return "We couldn't reach the server. Check your connection and try again.";
  }

  async function sendCode() {
    const typed = $("email").value.trim();
    if (!isEmail(typed)) {
      say("That email address doesn't look right.", "bad");
      return;
    }
    busy(true);
    say("One moment...");
    const answer = await post("/auth/v1/otp", { email: typed, create_user: false });
    busy(false);
    // An unknown address answers like a known one, so this page can't be
    // used to find out who plays.
    if (answer.status === 200 || answer.status === 400 || answer.status === 422) {
      email = typed;
      $("code").value = "";
      show("step-code");
      say("");
      return;
    }
    say(trouble(answer.status), "bad");
  }

  async function verify() {
    const digits = $("code").value.replace(/\s/g, "");
    if (!/^\d{6,10}$/.test(digits)) {
      say("Enter the 6-digit code from the email.", "bad");
      return;
    }
    busy(true);
    say("Checking...");
    const answer = await post("/auth/v1/verify", { type: "email", email, token: digits });
    busy(false);
    const access = answer.data && typeof answer.data.access_token === "string" ? answer.data.access_token : "";
    if (answer.status === 200 && access) {
      token = access;
      $("confirm-email").textContent = email;
      show("step-confirm");
      say("");
      return;
    }
    if (answer.status >= 400 && answer.status < 500 && answer.status !== 429) {
      say("That code didn't work. Check it, or use a different email to get a new one.", "bad");
      return;
    }
    say(trouble(answer.status), "bad");
  }

  async function remove() {
    busy(true);
    say("Deleting...");
    const answer = await post("/functions/v1/delete-account", {}, token);
    busy(false);
    if (answer.status === 200) {
      token = "";
      show("step-done");
      say("Done.", "good");
      return;
    }
    if (answer.status === 401) {
      token = "";
      show("step-email");
      say("Your check timed out. Please start again.", "bad");
      return;
    }
    say("We couldn't delete the account just now. Please try again, or email us.", "bad");
  }

  function restart() {
    token = "";
    show("step-email");
    say("");
  }

  if (!server.url || !server.anonKey) {
    say("This page isn't set up yet. Please email us to delete your account.", "bad");
    busy(true);
    return;
  }

  $("send").addEventListener("click", sendCode);
  $("email").addEventListener("keydown", (e) => { if (e.key === "Enter") sendCode(); });
  $("verify").addEventListener("click", verify);
  $("code").addEventListener("keydown", (e) => { if (e.key === "Enter") verify(); });
  $("restart").addEventListener("click", restart);
  $("delete").addEventListener("click", remove);
  $("cancel").addEventListener("click", () => {
    restart();
    say("Your account is kept.", "good");
  });
})();
