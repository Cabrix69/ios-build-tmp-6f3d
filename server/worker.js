// ABT Wallet — backend annunci
// GET  /api/announcements      elenco pubblico
// POST /api/announcements      pubblica (x-owner-key)
// POST /api/upload             carica immagine base64 (x-owner-key)
// GET  /api/image/:key         serve l'immagine
// POST /api/claim              imposta la chiave owner (una sola volta)
// DELETE /api/announcements/:id (x-owner-key)

const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
  "access-control-allow-origin": "*",
  "cache-control": "no-store"
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: JSON_HEADERS });
}

async function sha256Hex(text) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

let schemaReady = false;

async function ensureSchema(env) {
  if (schemaReady) return;
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS announcements (id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL, image_url TEXT, created_at TEXT NOT NULL)"
  ).run();
  const columns = await env.DB.prepare("PRAGMA table_info(announcements)").all();
  if (!(columns.results || []).some((column) => column.name === "expires_at")) {
    await env.DB.prepare("ALTER TABLE announcements ADD COLUMN expires_at TEXT").run();
  }
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS config (name TEXT PRIMARY KEY, value TEXT NOT NULL)"
  ).run();
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS recovery_codes (id TEXT PRIMARY KEY, email TEXT NOT NULL, code_hash TEXT NOT NULL, ip TEXT, attempts INTEGER NOT NULL DEFAULT 0, used INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL, expires_at TEXT NOT NULL)"
  ).run();
  const recoveryColumns = await env.DB.prepare("PRAGMA table_info(recovery_codes)").all();
  if (!(recoveryColumns.results || []).some((column) => column.name === "restore_nonce_hash")) {
    await env.DB.prepare("ALTER TABLE recovery_codes ADD COLUMN restore_nonce_hash TEXT").run();
  }
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS profiles (token_hash TEXT PRIMARY KEY, name TEXT NOT NULL, value_usd REAL NOT NULL, currency TEXT NOT NULL, updated_at TEXT NOT NULL)"
  ).run();
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS accounts (email TEXT PRIMARY KEY, token_hash TEXT NOT NULL, payload TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)"
  ).run();
  schemaReady = true;
}

async function ownerHash(env) {
  const row = await env.DB.prepare("SELECT value FROM config WHERE name = 'owner_hash'").first();
  return row && row.value ? row.value : null;
}

async function isOwner(request, env) {
  const key = request.headers.get("x-owner-key") || "";
  if (!key) return false;
  const stored = await ownerHash(env);
  if (!stored) return false;
  return stored === (await sha256Hex(key));
}

function base64ToBytes(value) {
  const clean = value.includes(",") ? value.split(",")[1] : value;
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i += 1) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

function clamp(value, max) {
  return String(value == null ? "" : value).trim().slice(0, max);
}

// MARK: recupero accesso

const RECOVERY_TTL_MS = 10 * 60 * 1000;
const RECOVERY_RESEND_MS = 45 * 1000;
const RECOVERY_MAX_ATTEMPTS = 5;
const RECOVERY_HOURLY_LIMIT = 5;

function normalizeEmail(value) {
  const email = clamp(value, 254).toLowerCase();
  return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email) ? email : null;
}

function randomCode() {
  const bytes = new Uint32Array(1);
  crypto.getRandomValues(bytes);
  return String(bytes[0] % 1000000).padStart(6, "0");
}

async function recoveryHash(env, email, code) {
  const pepper = clamp(env.RECOVERY_PEPPER, 200) || "abt-wallet-recovery-v1";
  return sha256Hex(`${pepper}:${email}:${code}`);
}

// MARK: account utente (backup sul server)

const ACCOUNT_MAX_BYTES = 600000;
const RESTORE_TOKEN_TTL_MS = 15 * 60 * 1000;

function randomToken() {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return [...bytes].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function hmacHex(env, text) {
  const pepper = clamp(env.ACCOUNT_PEPPER, 200) || clamp(env.RECOVERY_PEPPER, 200) || "abt-wallet-recovery-v1";
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(pepper), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const signature = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(text));
  return [...new Uint8Array(signature)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function makeRestoreToken(env, email, nonce) {
  const expires = Date.now() + RESTORE_TOKEN_TTL_MS;
  return `${expires}.${nonce}.${await hmacHex(env, `restore:${email}.${expires}.${nonce}`)}`;
}

async function readRestoreToken(env, email, token) {
  const parts = String(token || "").split(".");
  if (parts.length !== 3) return null;
  const [rawExpires, nonce, signature] = parts;
  const expires = Number(rawExpires);
  if (!Number.isFinite(expires) || expires < Date.now()) return null;
  if (!/^[a-f0-9]{32}$/.test(nonce)) return null;
  const expected = await hmacHex(env, `restore:${email}.${expires}.${nonce}`);
  return expected === signature ? { nonce } : null;
}

function recoveryEmailHTML(code, email) {
  const safeCode = escapeHTML(code);
  return `<!doctype html>
<html lang="it"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="color-scheme" content="dark"><title>ABT Wallet · codice di verifica</title></head>
<body style="margin:0;padding:0;background:#05070D;font-family:-apple-system,BlinkMacSystemFont,'SF Pro Display','Segoe UI',Roboto,Helvetica,Arial,sans-serif;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:#05070D;padding:34px 12px;">
<tr><td align="center">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px;background:#0C111C;border:1px solid #1D2942;border-radius:24px;">
<tr><td style="background:#1B5CFF;background-image:linear-gradient(135deg,#1B5CFF 0%,#0B2E7A 100%);padding:24px 26px;border-radius:23px 23px 0 0;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr>
<td width="46" style="vertical-align:middle;"><div style="width:42px;height:42px;border-radius:13px;background:#FFFFFF;text-align:center;line-height:42px;font-size:24px;font-weight:800;color:#1B5CFF;">A</div></td>
<td style="padding-left:12px;vertical-align:middle;"><div style="font-size:17px;font-weight:700;color:#FFFFFF;">ABT Wallet</div><div style="font-size:10px;font-weight:700;letter-spacing:1.6px;color:#C9DBFF;margin-top:3px;">RECUPERO ACCESSO</div></td>
<td align="right" style="vertical-align:middle;"><span style="display:inline-block;padding:5px 10px;border:1px solid #8FB5FF;border-radius:999px;font-size:10px;font-weight:600;color:#FFFFFF;">SICURO</span></td>
</tr></table>
</td></tr>
<tr><td style="padding:30px 26px 0;">
<div style="font-size:22px;font-weight:700;color:#F4F7FF;letter-spacing:-.3px;">Il tuo codice di verifica</div>
<p style="margin:10px 0 0;font-size:14px;line-height:1.6;color:#A9B6CF;">Hai chiesto di reimpostare il codice a 6 cifre del tuo ABT Wallet. Inserisci questo codice nell'app per continuare.</p>
</td></tr>
<tr><td style="padding:22px 26px 0;" align="center">
<div style="background:#111A2B;border:1px dashed #2E4670;border-radius:18px;padding:20px 10px;">
<div style="font-family:'SF Mono',SFMono-Regular,ui-monospace,Menlo,Consolas,monospace;font-size:34px;font-weight:700;letter-spacing:9px;color:#F4F7FF;">${safeCode}</div>
<div style="margin-top:9px;font-size:11px;font-weight:700;letter-spacing:.7px;color:#7FB2FF;">SCADE TRA 10 MINUTI</div>
</div>
</td></tr>
<tr><td style="padding:18px 26px 0;">
<p style="margin:0;font-size:12px;line-height:1.6;color:#7C8AA6;">Il codice è valido una sola volta. Se non hai richiesto tu il recupero, ignora questa email: nessuno può accedere all'account senza il codice.</p>
</td></tr>
<tr><td style="padding:20px 26px 0;"><div style="height:1px;background:#1D2942;"></div></td></tr>
<tr><td style="padding:16px 26px 26px;">
<p style="margin:0;font-size:11px;line-height:1.6;color:#6C7A96;">Inviata a <span style="color:#A9B6CF;">${escapeHTML(email)}</span> · ABT Wallet<br>Non condividere questo codice con nessuno.</p>
</td></tr>
</table>
<p style="max-width:560px;margin:16px auto 0;font-size:10px;line-height:1.5;color:#4E5B73;text-align:center;">ABT Wallet · Portafoglio personale · Messaggio automatico, non rispondere.</p>
</td></tr>
</table>
</body></html>`;
}

async function sendRecoveryEmail(env, to, code) {
  const senderEmail = clamp(env.SENDER_EMAIL, 254);
  if (!senderEmail) throw new Error("SENDER_EMAIL non configurata");
  const senderName = clamp(env.SENDER_NAME, 60) || "ABT Wallet";
  const subject = `ABT Wallet · ${code} è il tuo codice di verifica`;
  const html = recoveryEmailHTML(code, to);
  const text = `ABT Wallet\n\nIl tuo codice di verifica: ${code}\nScade tra 10 minuti.\n\nSe non hai richiesto il recupero, ignora questa email e non condividere il codice.`;

  if (env.RESEND_API_KEY) {
    const response = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { "content-type": "application/json", authorization: `Bearer ${env.RESEND_API_KEY}` },
      body: JSON.stringify({ from: `${senderName} <${senderEmail}>`, to: [to], subject, html, text })
    });
    if (!response.ok) throw new Error(`resend ${response.status}`);
    return;
  }

  if (env.BREVO_API_KEY) {
    const response = await fetch("https://api.brevo.com/v3/smtp/email", {
      method: "POST",
      headers: { "content-type": "application/json", accept: "application/json", "api-key": env.BREVO_API_KEY },
      body: JSON.stringify({
        sender: { name: senderName, email: senderEmail },
        to: [{ email: to }],
        subject,
        htmlContent: html,
        textContent: text
      })
    });
    if (!response.ok) throw new Error(`brevo ${response.status}`);
    return;
  }

  throw new Error("provider email non configurato");
}

function escapeHTML(value) {
  return String(value).replace(/[&<>"']/g, (char) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;"
  }[char]));
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: {
          "access-control-allow-origin": "*",
          "access-control-allow-methods": "GET,POST,DELETE,OPTIONS",
          "access-control-allow-headers": "content-type,x-owner-key"
        }
      });
    }

    try {
      await ensureSchema(env);
    } catch (error) {
      return json({ error: "database non disponibile", detail: String(error) }, 500);
    }

    if (url.pathname === "/" && request.method === "GET") {
      const count = await env.DB.prepare(
        "SELECT COUNT(*) AS total FROM announcements WHERE expires_at IS NULL OR expires_at > ?"
      )
        .bind(new Date().toISOString())
        .first();
      const { results: top } = await env.DB.prepare(
        "SELECT name, value_usd FROM profiles ORDER BY value_usd DESC LIMIT 10"
      ).all();
      const rows = (top || [])
        .map((row, index) => `<li>#${index + 1} ${escapeHTML(row.name)} — $${Number(row.value_usd).toLocaleString("it-IT", { maximumFractionDigits: 2 })}</li>`)
        .join("");
      return new Response(
        `<!doctype html><meta charset="utf-8"><title>ABT Wallet · Server</title>
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <style>body{font-family:-apple-system,system-ui,sans-serif;background:#050810;color:#f4f7ff;padding:40px;line-height:1.5;max-width:640px;margin:0 auto}
        code{background:#141e36;padding:2px 6px;border-radius:6px}a{color:#7fb2ff}li{margin:4px 0}</style>
        <h1>ABT Wallet · Server</h1>
        <p>Annunci pubblicati: <b>${count ? count.total : 0}</b>.</p>
        <p>Elenco annunci: <code>GET /api/announcements</code></p>
        <h2>Classifica globale</h2>
        <ol>${rows || "<li>Nessun partecipante</li>"}</ol>
        <p>La classifica è opt-in dall'app: mostra solo il nome scelto e il valore del portafoglio.</p>`,
        { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" } }
      );
    }

    if (url.pathname === "/api/health") {
      return json({ ok: true, service: "abt-announcements", time: new Date().toISOString() });
    }

    if (url.pathname === "/api/recovery/request" && request.method === "POST") {
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const email = normalizeEmail(payload.email);
      if (!email) return json({ error: "indirizzo email non valido" }, 400);
      if (!(env.RESEND_API_KEY || env.BREVO_API_KEY) || !clamp(env.SENDER_EMAIL, 254)) {
        return json({ error: "servizio email non ancora attivo", code: "email_not_configured" }, 503);
      }

      const now = Date.now();
      const ip = clamp(request.headers.get("cf-connecting-ip") || "", 64);
      const recent = await env.DB.prepare(
        "SELECT created_at FROM recovery_codes WHERE email = ? ORDER BY created_at DESC LIMIT 1"
      )
        .bind(email)
        .first();
      if (recent) {
        const elapsed = now - Date.parse(recent.created_at);
        if (elapsed < RECOVERY_RESEND_MS) {
          return json({ error: "attendi prima di richiedere un nuovo codice", retryAfter: Math.ceil((RECOVERY_RESEND_MS - elapsed) / 1000) }, 429);
        }
      }
      const hourly = await env.DB.prepare(
        "SELECT COUNT(*) AS total FROM recovery_codes WHERE (email = ? OR ip = ?) AND created_at > ?"
      )
        .bind(email, ip, new Date(now - 3600 * 1000).toISOString())
        .first();
      if (hourly && hourly.total >= RECOVERY_HOURLY_LIMIT) {
        return json({ error: "troppe richieste: riprova più tardi", retryAfter: 600 }, 429);
      }

      const code = randomCode();
      const item = {
        id: crypto.randomUUID(),
        email,
        code_hash: await recoveryHash(env, email, code),
        ip,
        created_at: new Date(now).toISOString(),
        expires_at: new Date(now + RECOVERY_TTL_MS).toISOString()
      };
      await env.DB.prepare(
        "INSERT INTO recovery_codes (id, email, code_hash, ip, created_at, expires_at) VALUES (?, ?, ?, ?, ?, ?)"
      )
        .bind(item.id, item.email, item.code_hash, item.ip, item.created_at, item.expires_at)
        .run();
      try {
        await sendRecoveryEmail(env, email, code);
      } catch (error) {
        await env.DB.prepare("DELETE FROM recovery_codes WHERE id = ?").bind(item.id).run();
        return json({ error: "invio email non riuscito" }, 502);
      }
      await env.DB.prepare("DELETE FROM recovery_codes WHERE expires_at < ?")
        .bind(new Date(now - 86400 * 1000).toISOString())
        .run();
      return json({ ok: true, expiresIn: 600 });
    }

    if (url.pathname === "/api/recovery/verify" && request.method === "POST") {
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const email = normalizeEmail(payload.email);
      const code = String(payload.code || "").trim();
      if (!email || !/^\d{6}$/.test(code)) return json({ error: "dati non validi" }, 400);

      const row = await env.DB.prepare(
        "SELECT id, code_hash, attempts, expires_at FROM recovery_codes WHERE email = ? AND used = 0 ORDER BY created_at DESC LIMIT 1"
      )
        .bind(email)
        .first();
      if (!row) return json({ error: "nessun codice attivo: richiedine uno nuovo" }, 400);
      if (Date.parse(row.expires_at) < Date.now()) return json({ error: "codice scaduto: richiedine uno nuovo" }, 400);
      if (row.attempts >= RECOVERY_MAX_ATTEMPTS) {
        return json({ error: "troppi tentativi: richiedi un nuovo codice" }, 429);
      }
      if (row.code_hash !== (await recoveryHash(env, email, code))) {
        await env.DB.prepare("UPDATE recovery_codes SET attempts = attempts + 1 WHERE id = ?").bind(row.id).run();
        return json({ error: "codice non corretto", attemptsLeft: Math.max(0, RECOVERY_MAX_ATTEMPTS - row.attempts - 1) }, 400);
      }
      const nonceBytes = new Uint8Array(16);
      crypto.getRandomValues(nonceBytes);
      const nonce = [...nonceBytes].map((b) => b.toString(16).padStart(2, "0")).join("");
      await env.DB.prepare("UPDATE recovery_codes SET used = 1, restore_nonce_hash = ? WHERE id = ?")
        .bind(await sha256Hex(nonce), row.id)
        .run();
      return json({ ok: true, email, restoreToken: await makeRestoreToken(env, email, nonce) });
    }

    // Backup del profilo: l'app invia lo snapshot del portafoglio a ogni modifica.
    if (url.pathname === "/api/account/save" && request.method === "POST") {
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const email = normalizeEmail(payload.email);
      const token = clamp(payload.token, 128);
      if (!email) return json({ error: "indirizzo email non valido" }, 400);
      if (token.length < 32) return json({ error: "credenziale account non valida" }, 400);
      if (!payload.payload || typeof payload.payload !== "object") {
        return json({ error: "dati account non validi" }, 400);
      }
      const serialized = JSON.stringify(payload.payload);
      if (serialized.length > ACCOUNT_MAX_BYTES) {
        return json({ error: "dati account troppo grandi", code: "payload_too_large" }, 413);
      }

      const tokenHash = await sha256Hex(token);
      const now = new Date().toISOString();
      const existing = await env.DB.prepare("SELECT token_hash FROM accounts WHERE email = ?").bind(email).first();
      if (existing) {
        if (existing.token_hash !== tokenHash) {
          return json({ error: "account collegato a un altro dispositivo", code: "account_token_mismatch" }, 409);
        }
        await env.DB.prepare("UPDATE accounts SET payload = ?, updated_at = ? WHERE email = ?")
          .bind(serialized, now, email)
          .run();
      } else {
        await env.DB.prepare(
          "INSERT INTO accounts (email, token_hash, payload, created_at, updated_at) VALUES (?, ?, ?, ?, ?)"
        )
          .bind(email, tokenHash, serialized, now, now)
          .run();
      }
      return json({ ok: true, updatedAt: now });
    }

    // Ripristino dopo reinstallazione: serve un restoreToken ottenuto verificando il codice via email.
    if (url.pathname === "/api/account/restore" && request.method === "POST") {
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const email = normalizeEmail(payload.email);
      const restoreToken = clamp(payload.restoreToken, 200);
      if (!email) return json({ error: "indirizzo email non valido" }, 400);
      const parsed = await readRestoreToken(env, email, restoreToken);
      if (!parsed) {
        return json({ error: "verifica email scaduta: richiedi un nuovo codice", code: "restore_token_invalid" }, 403);
      }
      const session = await env.DB.prepare(
        "SELECT id FROM recovery_codes WHERE email = ? AND restore_nonce_hash = ? AND used = 1 ORDER BY created_at DESC LIMIT 1"
      )
        .bind(email, await sha256Hex(parsed.nonce))
        .first();
      if (!session) {
        return json({ error: "codice già usato: richiedine uno nuovo", code: "restore_token_invalid" }, 403);
      }
      const row = await env.DB.prepare("SELECT payload, updated_at FROM accounts WHERE email = ?").bind(email).first();
      if (!row) {
        return json({ error: "nessun account salvato per questa email", code: "account_not_found" }, 404);
      }
      let data = null;
      try {
        data = JSON.parse(row.payload);
      } catch (error) {
        data = null;
      }
      if (!data) return json({ error: "dati account non leggibili", code: "account_corrupted" }, 500);

      // Il token di ripristino vale una sola volta.
      await env.DB.prepare("UPDATE recovery_codes SET restore_nonce_hash = NULL WHERE id = ?").bind(session.id).run();
      const token = randomToken();
      await env.DB.prepare("UPDATE accounts SET token_hash = ? WHERE email = ?")
        .bind(await sha256Hex(token), email)
        .run();
      return json({ ok: true, email, token, payload: data, savedAt: row.updated_at });
    }

    // Eliminazione dell'account e del backup dal server.
    if (url.pathname === "/api/account" && request.method === "DELETE") {
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const email = normalizeEmail(payload.email);
      const token = clamp(payload.token, 128);
      const restoreToken = clamp(payload.restoreToken, 200);
      if (!email || (!restoreToken && token.length < 32)) return json({ error: "dati non validi" }, 400);

      const row = await env.DB.prepare("SELECT token_hash FROM accounts WHERE email = ?").bind(email).first();
      if (!row) return json({ ok: true, deleted: false });

      let authenticated = false;
      if (restoreToken) {
        // Il restoreToken è stato verificato via email dall'utente; funziona anche se
        // il token di questo dispositivo è cambiato (reinstallazione, nuovo provisioning).
        const parsed = await readRestoreToken(env, email, restoreToken);
        authenticated = parsed != null;
      } else {
        authenticated = row.token_hash === (await sha256Hex(token));
      }

      if (!authenticated) {
        return json({ error: "account collegato a un altro dispositivo", code: "account_token_mismatch" }, 409);
      }

      await env.DB.prepare("DELETE FROM accounts WHERE email = ?").bind(email).run();
      await env.DB.prepare("DELETE FROM recovery_codes WHERE email = ?").bind(email).run();
      return json({ ok: true, deleted: true });
    }

    if (url.pathname === "/api/claim" && request.method === "POST") {
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const key = clamp(payload.key, 200);
      if (key.length < 8) return json({ error: "chiave troppo corta (min 8 caratteri)" }, 400);
      if (await ownerHash(env)) return json({ error: "backend già rivendicato" }, 409);
      await env.DB.prepare("INSERT INTO config (name, value) VALUES ('owner_hash', ?)")
        .bind(await sha256Hex(key))
        .run();
      return json({ ok: true });
    }

    if (url.pathname === "/api/announcements" && request.method === "GET") {
      const { results } = await env.DB.prepare(
        "SELECT id, title, body, image_url, created_at, expires_at FROM announcements WHERE expires_at IS NULL OR expires_at > ? ORDER BY created_at DESC LIMIT 30"
      )
        .bind(new Date().toISOString())
        .all();
      return json({ items: results || [] });
    }

    if (url.pathname === "/api/announcements" && request.method === "POST") {
      if (!(await isOwner(request, env))) return json({ error: "non autorizzato" }, 401);
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const title = clamp(payload.title, 120);
      const body = clamp(payload.body, 3000);
      const imageURL = payload.imageURL ? clamp(payload.imageURL, 600) : null;
      const expiresAt = payload.expiresAt ? clamp(payload.expiresAt, 40) : null;
      if (!title || !body) return json({ error: "titolo e testo sono obbligatori" }, 400);
      const item = {
        id: crypto.randomUUID(),
        title,
        body,
        image_url: imageURL,
        created_at: new Date().toISOString(),
        expires_at: expiresAt
      };
      await env.DB.prepare(
        "INSERT INTO announcements (id, title, body, image_url, created_at, expires_at) VALUES (?, ?, ?, ?, ?, ?)"
      )
        .bind(item.id, item.title, item.body, item.image_url, item.created_at, item.expires_at)
        .run();
      return json({ ok: true, item }, 201);
    }

    if (url.pathname === "/api/profiles" && request.method === "GET") {
      const { results } = await env.DB.prepare(
        "SELECT name, value_usd, currency, updated_at FROM profiles ORDER BY value_usd DESC LIMIT 50"
      ).all();
      return json({ items: results || [] });
    }

    if (url.pathname === "/api/profiles" && request.method === "POST") {
      const token = request.headers.get("x-profile-token") || "";
      if (token.length < 16) return json({ error: "token non valido" }, 400);
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const name = clamp(payload.name, 40);
      const currency = (clamp(payload.currency, 5) || "USD").toUpperCase();
      const valueUSD = Number(payload.valueUSD);
      if (!name || !Number.isFinite(valueUSD) || valueUSD < 0) {
        return json({ error: "dati non validi" }, 400);
      }
      const hash = await sha256Hex(token);
      await env.DB.prepare(
        "INSERT INTO profiles (token_hash, name, value_usd, currency, updated_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT(token_hash) DO UPDATE SET name = excluded.name, value_usd = excluded.value_usd, currency = excluded.currency, updated_at = excluded.updated_at"
      )
        .bind(hash, name, valueUSD, currency, new Date().toISOString())
        .run();
      return json({ ok: true });
    }

    if (url.pathname === "/api/profiles" && request.method === "DELETE") {
      const token = request.headers.get("x-profile-token") || "";
      if (token.length < 16) return json({ error: "token non valido" }, 400);
      await env.DB.prepare("DELETE FROM profiles WHERE token_hash = ?")
        .bind(await sha256Hex(token))
        .run();
      return json({ ok: true });
    }

    if (url.pathname.startsWith("/api/announcements/") && request.method === "DELETE") {
      if (!(await isOwner(request, env))) return json({ error: "non autorizzato" }, 401);
      const id = url.pathname.split("/").pop();
      await env.DB.prepare("DELETE FROM announcements WHERE id = ?").bind(id).run();
      return json({ ok: true });
    }

    if (url.pathname === "/api/upload" && request.method === "POST") {
      if (!(await isOwner(request, env))) return json({ error: "non autorizzato" }, 401);
      let payload = {};
      try {
        payload = await request.json();
      } catch (error) {
        return json({ error: "json non valido" }, 400);
      }
      const raw = String(payload.image || "");
      if (!raw) return json({ error: "immagine mancante" }, 400);
      if (raw.length > 7_000_000) return json({ error: "immagine troppo grande (max ~5 MB)" }, 413);
      const contentType = clamp(payload.contentType, 60) || "image/jpeg";
      if (!["image/jpeg", "image/png", "image/webp"].includes(contentType)) {
        return json({ error: "formato immagine non supportato" }, 415);
      }
      const bytes = base64ToBytes(raw);
      const key = crypto.randomUUID() + (contentType === "image/png" ? ".png" : contentType === "image/webp" ? ".webp" : ".jpg");
      await env.FILES.put(key, bytes, { httpMetadata: { contentType, cacheControl: "public, max-age=31536000" } });
      return json({ ok: true, url: "/api/image/" + key }, 201);
    }

    if (url.pathname.startsWith("/api/image/") && request.method === "GET") {
      const key = url.pathname.replace("/api/image/", "");
      const object = await env.FILES.get(key);
      if (!object) return new Response("Not found", { status: 404 });
      return new Response(object.body, {
        headers: {
          "content-type": (object.httpMetadata && object.httpMetadata.contentType) || "image/jpeg",
          "cache-control": "public, max-age=31536000",
          "access-control-allow-origin": "*"
        }
      });
    }

    return json({ error: "not found" }, 404);
  }
};
