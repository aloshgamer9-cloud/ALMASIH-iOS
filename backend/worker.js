const MAX_BYTES = 1024 * 1024;
const MAX_IPA_BYTES = 90 * 1024 * 1024;
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET,POST,DELETE,OPTIONS",
  "Access-Control-Allow-Headers": "Authorization,Content-Type",
  "Cache-Control": "no-store"
};

function json(data, status = 200, extra = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...CORS, ...extra, "Content-Type": "application/json; charset=utf-8" }
  });
}

function randomHex(bytes = 32) {
  const data = crypto.getRandomValues(new Uint8Array(bytes));
  return Array.from(data, value => value.toString(16).padStart(2, "0")).join("");
}

async function hash(value) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), value => value.toString(16).padStart(2, "0")).join("");
}

function bearerToken(request) {
  const supplied = request.headers.get("Authorization") || "";
  return supplied.startsWith("Bearer ") ? supplied.slice(7).trim() : "";
}
function ownerAuthorized(request, env) {
  const supplied = bearerToken(request);
  return Boolean(env.STORE_OWNER_TOKEN && env.STORE_OWNER_TOKEN.length >= 32) &&
    supplied.length >= 32 && supplied === env.STORE_OWNER_TOKEN;
}
function adminAuthorized(request, env) {
  const supplied = bearerToken(request);
  const adminOK = Boolean(env.STORE_ADMIN_TOKEN) && supplied === env.STORE_ADMIN_TOKEN;
  return adminOK || ownerAuthorized(request, env);
}

async function memberFromRequest(request, env) {
  if (ownerAuthorized(request, env)) return { id: "owner", expires_at: 253402300799999 };
  const supplied = request.headers.get("Authorization") || "";
  if (!supplied.startsWith("Bearer ")) return null;
  const token = supplied.slice(7).trim();
  if (token.length < 32) return null;
  const tokenHash = await hash(token);
  const result = await env.STORE_DB.prepare(
    "SELECT id, expires_at FROM store_members WHERE token_hash = ? AND revoked_at IS NULL AND expires_at > ? LIMIT 1"
  ).bind(tokenHash, Date.now()).first();
  return result || null;
}

async function requireMember(request, env) {
  const member = await memberFromRequest(request, env);
  return member ? { member } : { response: json({ error: "Membership required or expired." }, 401) };
}

function safeApp(item, base) {
  return {
    id: item.id,
    name: item.name,
    description: item.description,
    category: item.category,
    version: item.version,
    iconURL: `${base}/store/file/${item.id}/icon`,
    downloadURL: `${base}/store/file/${item.id}/ipa`,
    publishedAt: item.publishedAt
  };
}

async function handleRedeem(request, env) {
  let body;
  try { body = await request.json(); } catch { return json({ error: "Invalid JSON." }, 400); }
  const code = String(body.code || "").trim().toUpperCase();
  if (!/^ALM-[A-F0-9]{24}$/.test(code)) return json({ error: "Invalid invitation code." }, 400);

  const now = Date.now();
  const codeHash = await hash(code);
  const memberId = crypto.randomUUID();
  const token = randomHex(32);
  const tokenHash = await hash(token);
  const expiresAt = now + 30 * 24 * 60 * 60 * 1000;
  const consume = env.STORE_DB.prepare(
    "UPDATE invite_codes SET used_at = ? WHERE code_hash = ? AND used_at IS NULL AND revoked_at IS NULL AND expires_at > ? RETURNING id"
  ).bind(now, codeHash, now);
  const createMember = env.STORE_DB.prepare(
    "INSERT INTO store_members (id, token_hash, created_at, expires_at, invite_id) SELECT ?, ?, ?, ?, id FROM invite_codes WHERE code_hash = ? AND used_at = ?"
  ).bind(memberId, tokenHash, now, expiresAt, codeHash, now);

  const results = await env.STORE_DB.batch([consume, createMember]);
  const consumed = results[0]?.results?.length === 1;
  const created = Number(results[1]?.meta?.changes || 0) === 1;
  if (!consumed || !created) return json({ error: "Invitation is invalid, expired, or already used." }, 403);

  return json({ token, memberId, expiresAt }, 201);
}

async function handleCreateInvites(request, env) {
  if (!adminAuthorized(request, env)) return json({ error: "Unauthorized." }, 401);
  let body;
  try { body = await request.json(); } catch { return json({ error: "Invalid JSON." }, 400); }
  const count = Math.max(1, Math.min(50, Math.floor(Number(body.count) || 1)));
  const now = Date.now();
  const codes = [];
  const statements = [];

  for (let index = 0; index < count; index++) {
    const code = `ALM-${randomHex(12).toUpperCase()}`;
    const codeHash = await hash(code);
    codes.push(code);
    statements.push(env.STORE_DB.prepare(
      "INSERT INTO invite_codes (id, code_hash, created_at, expires_at) VALUES (?, ?, ?, ?)"
    ).bind(crypto.randomUUID(), codeHash, now, now + 30 * 24 * 60 * 60 * 1000));
  }

  await env.STORE_DB.batch(statements);
  return json({ success: true, codes, inviteValidityDays: 30, membershipDays: 30 }, 201);
}

async function handleUploadApp(request, env, base) {
  if (!adminAuthorized(request, env)) return json({ error: "Unauthorized." }, 401);
  const form = await request.formData();
  const name = String(form.get("name") || "").trim();
  const description = String(form.get("description") || "").trim();
  const version = String(form.get("version") || "").trim();
  const category = String(form.get("category") || "");
  const ipa = form.get("ipa");
  const icon = form.get("icon");

  if (!name || !version || !["app", "game"].includes(category) ||
      !(ipa instanceof File) || !(icon instanceof File)) {
    return json({ error: "Missing or invalid app metadata, IPA, or icon." }, 400);
  }
  if (!ipa.name.toLowerCase().endsWith(".ipa") || ipa.size < 1 || ipa.size > MAX_IPA_BYTES) {
    return json({ error: "IPA must be a non-empty .ipa file under 90 MB." }, 400);
  }
  if (!icon.type.startsWith("image/") || icon.size < 1 || icon.size > 5 * 1024 * 1024) {
    return json({ error: "Icon must be an image under 5 MB." }, 400);
  }

  const id = crypto.randomUUID();
  const ipaKey = `apps/${id}/${encodeURIComponent(ipa.name)}`;
  const iconKey = `apps/${id}/icon`;
  await env.STORE_FILES.put(ipaKey, ipa.stream(), { httpMetadata: { contentType: "application/octet-stream" } });
  await env.STORE_FILES.put(iconKey, icon.stream(), { httpMetadata: { contentType: icon.type } });

  const item = { id, name, description, category, version, ipaKey, iconKey, published: true, publishedAt: Date.now() };
  await env.STORE_APPS.put(id, JSON.stringify(item));
  return json({ success: true, app: safeApp(item, base) }, 201);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: { ...CORS, "Access-Control-Max-Age": "86400" } });

    try {
      if (request.method === "GET" && url.pathname === "/health") {
        return json({ status: "online", service: "ALMASIH Backend", version: "1.2.0" });
      }

      if (request.method === "GET" && url.pathname === "/speed/download") {
        const requested = Number(url.searchParams.get("bytes") || 524288);
        const size = Number.isFinite(requested) ? Math.max(1, Math.min(Math.floor(requested), MAX_BYTES)) : 524288;
        const data = new Uint8Array(size);
        for (let index = 0; index < size; index++) data[index] = index % 251;
        return new Response(data, { status: 200, headers: {
          "Content-Type": "application/octet-stream", "Content-Length": String(size),
          "Cache-Control": "no-store", "Access-Control-Allow-Origin": "*"
        } });
      }

      if (request.method === "POST" && url.pathname === "/speed/upload") {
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
        } catch { return json({ error: "Upload failed" }, 400); }
        return json({ status: "success", receivedBytes });
      }

      if (request.method === "POST" && url.pathname === "/store/auth/owner") {
        if (!ownerAuthorized(request, env)) return json({ error: "Invalid owner key." }, 401);
        return json({ success: true, role: "owner" });
      }
      if (request.method === "POST" && url.pathname === "/store/auth/redeem") return await handleRedeem(request, env);
      if (request.method === "POST" && url.pathname === "/store/admin/invites") return await handleCreateInvites(request, env);
      if (request.method === "POST" && url.pathname === "/store/admin/apps") return await handleUploadApp(request, env, url.origin);

      if (url.pathname === "/store/apps" && request.method === "GET") {
        const auth = await requireMember(request, env);
        if (auth.response) return auth.response;
        const ids = await env.STORE_APPS.list();
        const apps = [];
        for (const key of ids.keys) {
          const item = await env.STORE_APPS.get(key.name, "json");
          if (item?.published === true) apps.push(safeApp(item, url.origin));
        }
        apps.sort((a, b) => (b.publishedAt || 0) - (a.publishedAt || 0));
        return json({ apps, expiresAt: auth.member.expires_at });
      }

      const adminDelete = url.pathname.match(/^\/store\/admin\/apps\/([a-f0-9-]+)$/i);
      if (adminDelete && request.method === "DELETE") {
        if (!adminAuthorized(request, env)) return json({ error: "Unauthorized." }, 401);
        const item = await env.STORE_APPS.get(adminDelete[1], "json");
        if (!item) return json({ error: "App not found." }, 404);
        item.published = false;
        item.unpublishedAt = Date.now();
        await env.STORE_APPS.put(item.id, JSON.stringify(item));
        if (item.ipaKey) await env.STORE_FILES.delete(item.ipaKey);
        if (item.iconKey) await env.STORE_FILES.delete(item.iconKey);
        return json({ success: true });
      }

      if (url.pathname === "/store/admin/members" && request.method === "GET") {
        if (!adminAuthorized(request, env)) return json({ error: "Unauthorized." }, 401);
        const result = await env.STORE_DB.prepare(
          "SELECT id, created_at, expires_at, revoked_at FROM store_members ORDER BY created_at DESC LIMIT 200"
        ).all();
        return json({ members: result.results || [] });
      }

      const revokeMember = url.pathname.match(/^\/store\/admin\/members\/([a-f0-9-]+)\/revoke$/i);
      if (revokeMember && request.method === "POST") {
        if (!adminAuthorized(request, env)) return json({ error: "Unauthorized." }, 401);
        const result = await env.STORE_DB.prepare(
          "UPDATE store_members SET revoked_at = ? WHERE id = ? AND revoked_at IS NULL"
        ).bind(Date.now(), revokeMember[1]).run();
        return json({ success: Number(result.meta.changes || 0) === 1 });
      }

      if (url.pathname.startsWith("/store/file/") && request.method === "GET") {
        const match = url.pathname.match(/^\/store\/file\/([a-f0-9-]+)\/(icon|ipa)$/i);
        if (!match) return json({ error: "Not found." }, 404);
        if (match[2] === "ipa") {
          const auth = await requireMember(request, env);
          if (auth.response) return auth.response;
        }
        const item = await env.STORE_APPS.get(match[1], "json");
        if (!item || item.published !== true) return json({ error: "Not found." }, 404);
        const key = match[2] === "icon" ? (item.iconKey || `apps/${item.id}/icon`) : item.ipaKey;
        const object = key ? await env.STORE_FILES.get(key) : null;
        if (!object) return json({ error: "Not found." }, 404);
        const headers = new Headers({ ...CORS, "Cache-Control": "private, no-store" });
        object.writeHttpMetadata(headers);
        if (match[2] === "ipa") headers.set("Content-Disposition", `attachment; filename="${item.id}.ipa"`);
        return new Response(object.body, { headers });
      }

      return json({ error: "Route not found" }, 404);
    } catch (error) {
      return json({ error: "Backend operation failed.", detail: String(error?.message || error) }, 500);
    }
  }
};
