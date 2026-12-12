const MAX_BYTES = 1024 * 1024;
const MAX_JSON_BYTES = 16 * 1024;

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, POST, DELETE, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization"
    }
  });
}

function makeId() {
  return crypto.randomUUID();
}

function makeInviteCode() {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const bytes = new Uint8Array(12);
  crypto.getRandomValues(bytes);
  let value = "";
  for (const byte of bytes) value += alphabet[byte % alphabet.length];
  return value.match(/.{1,4}/g).join("-");
}

async function readJson(request) {
  const length = Number(request.headers.get("Content-Length") || 0);
  if (length > MAX_JSON_BYTES) throw new Error("Request body is too large");
  const text = await request.text();
  if (text.length > MAX_JSON_BYTES) throw new Error("Request body is too large");
  try {
    return JSON.parse(text);
  } catch {
    throw new Error("Invalid JSON");
  }
}

function validText(value, max = 200) {
  return typeof value === "string" && value.trim().length > 0 && value.trim().length <= max;
}

function isHttpsUrl(value) {
  try {
    return new URL(value).protocol === "https:";
  } catch {
    return false;
  }
}

function isOwner(request, env) {
  const secret = env.STORE_OWNER_TOKEN;
  const header = request.headers.get("Authorization") || "";
  return typeof secret === "string" && secret.length >= 24 &&
    header === "Bearer " + secret;
}

async function ownerRequired(request, env) {
  return isOwner(request, env) ? null : json({ error: "Unauthorized" }, 401);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (request.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET, POST, DELETE, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type, Authorization",
          "Access-Control-Max-Age": "86400"
        }
      });
    }

    if (request.method === "GET" && path === "/health") {
      return json({ status: "online", service: "ALMASIH Backend", version: "1.2.0" });
    }

    if (request.method === "GET" && path === "/speed/download") {
      const requested = Number(url.searchParams.get("bytes") || 524288);
      const size = Number.isFinite(requested)
        ? Math.max(1, Math.min(Math.floor(requested), MAX_BYTES))
        : 524288;
      const data = new Uint8Array(size);
      for (let i = 0; i < size; i++) data[i] = i % 251;
      return new Response(data, {
        status: 200,
        headers: {
          "Content-Type": "application/octet-stream",
          "Content-Length": String(size),
          "Cache-Control": "no-store",
          "Access-Control-Allow-Origin": "*"
        }
      });
    }

    if (request.method === "POST" && path === "/speed/upload") {
      const length = Number(request.headers.get("Content-Length") || 0);
      if (length > MAX_BYTES) return json({ error: "Upload limit is 1 MB" }, 413);
      if (!request.body) return json({ error: "Empty upload" }, 400);
      const reader = request.body.getReader();
      let receivedBytes = 0;
      try {
        while (true) {
          const { done, value } = await reader.read();
          if (done) break;
          receivedBytes += value.length;
          if (receivedBytes > MAX_BYTES) {
            await reader.cancel();
            return json({ error: "Upload limit is 1 MB" }, 413);
          }
        }
      } catch {
        return json({ error: "Upload failed" }, 400);
      }
      return json({ status: "success", receivedBytes });
    }

    if (request.method === "GET" && path === "/apps") {
      if (!env.DB) return json({ error: "D1 binding DB is missing" }, 500);
      try {
        const result = await env.DB.prepare(
          "SELECT id, name, version, description, icon_url, ipa_url, created_at FROM apps ORDER BY created_at DESC"
        ).all();
        return json({ apps: result.results || [] });
      } catch {
        return json({ error: "Could not read apps. Check the D1 schema." }, 500);
      }
    }

    if (request.method === "POST" && path === "/subscribe/redeem") {
      if (!env.DB) return json({ error: "D1 binding DB is missing" }, 500);
      let body;
      try {
        body = await readJson(request);
      } catch (error) {
        return json({ error: error.message }, 400);
      }
      const code = typeof body.code === "string" ? body.code.trim().toUpperCase() : "";
      const deviceId = typeof body.device_id === "string" ? body.device_id.trim() : "";
      if (!validText(code, 32) || !validText(deviceId, 128)) {
        return json({ error: "A valid code and device_id are required" }, 400);
      }
      const subscription = await env.DB.prepare(
        "SELECT id, duration_days, expires_at, is_active FROM subscriptions WHERE invite_code = ?"
      ).bind(code).first();
      if (!subscription || subscription.is_active !== 1 || subscription.expires_at) {
        return json({ error: "Invite code is invalid, inactive, or already used" }, 400);
      }
      const now = new Date();
      const expires = new Date(now.getTime() + Number(subscription.duration_days || 30) * 86400000);
      const activatedAt = now.toISOString();
      const expiresAt = expires.toISOString();
      try {
        const update = env.DB.prepare(
          "UPDATE subscriptions SET expires_at = ? WHERE id = ? AND is_active = 1 AND expires_at IS NULL"
        ).bind(expiresAt, subscription.id);
        const insert = env.DB.prepare(
          "INSERT INTO redemptions (id, subscription_id, device_id, activated_at, expires_at) SELECT ?, id, ?, ?, ? FROM subscriptions WHERE id = ? AND expires_at = ? AND is_active = 1"
        ).bind(makeId(), deviceId, activatedAt, expiresAt, subscription.id, expiresAt);
        const results = await env.DB.batch([update, insert]);
        if (!results[0]?.meta?.changes || !results[1]?.meta?.changes) {
          return json({ error: "Invite code has already been used" }, 409);
        }
        return json({ status: "activated", duration_days: Number(subscription.duration_days || 30), expires_at: expiresAt });
      } catch {
        return json({ error: "Could not activate subscription. Check the D1 schema." }, 500);
      }
    }

    if (path.startsWith("/owner/")) {
      const denied = await ownerRequired(request, env);
      if (denied) return denied;
      if (!env.DB) return json({ error: "D1 binding DB is missing" }, 500);

      if (request.method === "POST" && path === "/owner/invites") {
        let body = {};
        try {
          body = await readJson(request);
        } catch (error) {
          return json({ error: error.message }, 400);
        }
        const duration = Number(body.duration_days ?? 30);
        if (!Number.isInteger(duration) || duration < 1 || duration > 3650) {
          return json({ error: "duration_days must be between 1 and 3650" }, 400);
        }
        const id = makeId();
        const code = makeInviteCode();
        try {
          await env.DB.prepare(
            "INSERT INTO subscriptions (id, invite_code, duration_days, is_active) VALUES (?, ?, ?, 1)"
          ).bind(id, code, duration).run();
          return json({ status: "created", invite_code: code, duration_days: duration }, 201);
        } catch {
          return json({ error: "Could not create invite. Check the D1 schema." }, 500);
        }
      }

      if (request.method === "GET" && path === "/owner/subscriptions") {
        try {
          const result = await env.DB.prepare(
            "SELECT id, invite_code, duration_days, created_at, expires_at, is_active FROM subscriptions ORDER BY created_at DESC LIMIT 500"
          ).all();
          return json({ subscriptions: result.results || [] });
        } catch {
          return json({ error: "Could not read subscriptions. Check the D1 schema." }, 500);
        }
      }

      if (request.method === "POST" && path === "/owner/apps") {
        let body;
        try {
          body = await readJson(request);
        } catch (error) {
          return json({ error: error.message }, 400);
        }
        const name = typeof body.name === "string" ? body.name.trim() : "";
        const version = typeof body.version === "string" ? body.version.trim() : "";
        const description = typeof body.description === "string" ? body.description.trim() : "";
        const iconUrl = typeof body.icon_url === "string" ? body.icon_url.trim() : "";
        const ipaUrl = typeof body.ipa_url === "string" ? body.ipa_url.trim() : "";
        if (!validText(name, 100) || !validText(version, 40) || !isHttpsUrl(ipaUrl) ||
            (iconUrl && !isHttpsUrl(iconUrl)) || description.length > 1000) {
          return json({ error: "Provide valid name, version, HTTPS ipa_url, optional HTTPS icon_url, and description up to 1000 characters" }, 400);
        }
        const id = makeId();
        try {
          await env.DB.prepare(
            "INSERT INTO apps (id, name, version, description, icon_url, ipa_url) VALUES (?, ?, ?, ?, ?, ?)"
          ).bind(id, name, version, description, iconUrl, ipaUrl).run();
          return json({ status: "created", id }, 201);
        } catch {
          return json({ error: "Could not add app. Check the D1 schema." }, 500);
        }
      }

      if (request.method === "GET" && path === "/owner/apps") {
        try {
          const result = await env.DB.prepare(
            "SELECT id, name, version, description, icon_url, ipa_url, created_at FROM apps ORDER BY created_at DESC"
          ).all();
          return json({ apps: result.results || [] });
        } catch {
          return json({ error: "Could not read apps. Check the D1 schema." }, 500);
        }
      }

      const deleteMatch = path.match(/^\/owner\/apps\/([a-f0-9-]{36})$/i);
      if (request.method === "DELETE" && deleteMatch) {
        try {
          const result = await env.DB.prepare("DELETE FROM apps WHERE id = ?").bind(deleteMatch[1]).run();
          return result.meta?.changes
            ? json({ status: "deleted" })
            : json({ error: "App not found" }, 404);
        } catch {
          return json({ error: "Could not delete app" }, 500);
        }
      }
      return json({ error: "Owner route not found" }, 404);
    }

    return json({ error: "Route not found" }, 404);
  }
};
