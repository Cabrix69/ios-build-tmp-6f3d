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
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS config (name TEXT PRIMARY KEY, value TEXT NOT NULL)"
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
      const count = await env.DB.prepare("SELECT COUNT(*) AS total FROM announcements").first();
      return new Response(
        `<!doctype html><meta charset="utf-8"><title>ABT Wallet · Annunci</title>
        <style>body{font-family:-apple-system,system-ui,sans-serif;background:#050810;color:#f4f7ff;padding:40px;line-height:1.5}
        code{background:#141e36;padding:2px 6px;border-radius:6px}a{color:#7fb2ff}</style>
        <h1>ABT Wallet · Annunci</h1>
        <p>Backend pubblico degli annunci dell'app. Annunci pubblicati: <b>${count ? count.total : 0}</b>.</p>
        <p>Elenco: <code>GET /api/announcements</code></p>
        <p>Pubblicazione protetta dalla chiave owner impostata dall'app.</p>`,
        { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" } }
      );
    }

    if (url.pathname === "/api/health") {
      return json({ ok: true, service: "abt-announcements", time: new Date().toISOString() });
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
        "SELECT id, title, body, image_url, created_at FROM announcements ORDER BY created_at DESC LIMIT 30"
      ).all();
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
      if (!title || !body) return json({ error: "titolo e testo sono obbligatori" }, 400);
      const item = {
        id: crypto.randomUUID(),
        title,
        body,
        image_url: imageURL,
        created_at: new Date().toISOString()
      };
      await env.DB.prepare(
        "INSERT INTO announcements (id, title, body, image_url, created_at) VALUES (?, ?, ?, ?, ?)"
      )
        .bind(item.id, item.title, item.body, item.image_url, item.created_at)
        .run();
      return json({ ok: true, item }, 201);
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
