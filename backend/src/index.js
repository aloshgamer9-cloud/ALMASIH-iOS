const MAX_BYTES = 1024 * 1024; // 1 MB

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type"
    }
  });
}

export default {
  async fetch(request) {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type",
          "Access-Control-Max-Age": "86400"
        }
      });
    }

    if (request.method === "GET" && url.pathname === "/health") {
      return json({
        status: "online",
        service: "ALMASIH Backend",
        version: "1.1.0"
      });
    }

    if (request.method === "GET" && url.pathname === "/speed/download") {
      const requested = Number(url.searchParams.get("bytes") || 524288);
      const size = Number.isFinite(requested)
        ? Math.max(1, Math.min(Math.floor(requested), MAX_BYTES))
        : 524288;

      const data = new Uint8Array(size);

      for (let i = 0; i < size; i++) {
        data[i] = i % 251;
      }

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

    if (request.method === "POST" && url.pathname === "/speed/upload") {
      const length = Number(request.headers.get("Content-Length") || 0);

      if (length > MAX_BYTES) {
        return json({ error: "Upload limit is 1 MB" }, 413);
      }

      if (!request.body) {
        return json({ error: "Empty upload" }, 400);
      }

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

      return json({
        status: "success",
        receivedBytes
      });
    }

    return json({ error: "Route not found" }, 404);
  }
};