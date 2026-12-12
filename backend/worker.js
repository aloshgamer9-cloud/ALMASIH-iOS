const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET,POST,DELETE,OPTIONS",
  "Access-Control-Allow-Headers": "Authorization,Content-Type"
};

function response(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...cors, "Content-Type": "application/json; charset=utf-8" }
  });
}

function authorized(request, env) {
  const value = request.headers.get("Authorization") || "";
  return env.STORE_ADMIN_TOKEN && value === `Bearer ${env.STORE_ADMIN_TOKEN}`;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null, { headers: cors });

    if (url.pathname === "/store/apps" && request.method === "GET") {
      const ids = await env.STORE_APPS.list();
      const apps = [];
      for (const key of ids.keys) {
        const item = await env.STORE_APPS.get(key.name, "json");
        if (item && item.published === true) apps.push(item);
      }
      apps.sort((a, b) => (b.publishedAt || 0) - (a.publishedAt || 0));
      return response({ apps });
    }

    if (url.pathname === "/store/admin/apps" && request.method === "POST") {
      if (!authorized(request, env)) return response({ error: "Unauthorized" }, 401);

      const form = await request.formData();
      const name = String(form.get("name") || "").trim();
      const description = String(form.get("description") || "").trim();
      const version = String(form.get("version") || "").trim();
      const category = String(form.get("category") || "");
      const ipa = form.get("ipa");
      const icon = form.get("icon");

      if (!name || !version || !["app", "game"].includes(category) ||
          !(ipa instanceof File) || !(icon instanceof File)) {
        return response({ error: "Missing or invalid app metadata, IPA, or icon." }, 400);
      }
      if (!ipa.name.toLowerCase().endsWith(".ipa") || ipa.size > 500 * 1024 * 1024) {
        return response({ error: "IPA must be a valid .ipa file under 500 MB." }, 400);
      }
      if (!icon.type.startsWith("image/") || icon.size > 5 * 1024 * 1024) {
        return response({ error: "Icon must be an image under 5 MB." }, 400);
      }

      const id = crypto.randomUUID();
      const ipaKey = `apps/${id}/${encodeURIComponent(ipa.name)}`;
      const iconKey = `apps/${id}/icon`;
      await env.STORE_FILES.put(ipaKey, ipa.stream(), {
        httpMetadata: { contentType: "application/octet-stream" }
      });
      await env.STORE_FILES.put(iconKey, icon.stream(), {
        httpMetadata: { contentType: icon.type }
      });

      const base = url.origin;
      const item = {
        id, name, description, category, version,
        iconURL: `${base}/store/file/${id}/icon`,
        ipaKey,
        downloadURL: `${base}/store/file/${id}/ipa`,
        published: true,
        publishedAt: Date.now()
      };
      await env.STORE_APPS.put(id, JSON.stringify(item));
      return response({ success: true, app: item }, 201);
    }

    const fileMatch = url.pathname.match(/^\/store\/file\/([a-f0-9-]+)\/(icon|ipa)$/i);
    if (fileMatch && request.method === "GET") {
      const [, id, kind] = fileMatch;
      const item = await env.STORE_APPS.get(id, "json");
      if (!item || item.published !== true) return new Response("Not found", { status: 404, headers: cors });
      const key = kind === "icon" ? `apps/${id}/icon` : Object.keys(item).includes("ipaKey") ? item.ipaKey : null;
      const object = key ? await env.STORE_FILES.get(key) : null;
      if (!object) return new Response("Not found", { status: 404, headers: cors });
      const headers = new Headers(cors);
      object.writeHttpMetadata(headers);
      headers.set("Cache-Control", "public, max-age=300");
      if (kind === "ipa") headers.set("Content-Disposition", `attachment; filename="${id}.ipa"`);
      return new Response(object.body, { headers });
    }

    return response({ error: "Not found" }, 404);
  }
};
