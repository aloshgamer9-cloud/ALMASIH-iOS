const MAX_BYTES = 1024 * 1024;
const MAX_JSON_BYTES = 16 * 1024;

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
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
          "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type, Authorization",
          "Access-Control-Max-Age": "86400"
        }
      });
    }

    if (request.method === "GET" && path === "/health") {
      return json({ status: "online", service: "ALMASIH Backend", version: "1.2.1" });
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

    if (request.method === "GET" && path === "/subscribe/status") {
      if (!env.DB) return json({ error: "D1 binding DB is missing" }, 500);
      const deviceId = new URL(request.url).searchParams.get("device_id")?.trim() || "";
      if (!validText(deviceId, 128)) {
        return json({ error: "A valid device_id is required" }, 400);
      }
      try {
        const record = await env.DB.prepare(
          "SELECT s.is_active, r.expires_at FROM redemptions r JOIN subscriptions s ON s.id = r.subscription_id WHERE r.device_id = ? ORDER BY r.activated_at DESC LIMIT 1"
        ).bind(deviceId).first();
        if (!record) return json({ active: false, status: "not_found" });
        const expiry = new Date(record.expires_at);
        const active = record.is_active === 1 && Number.isFinite(expiry.getTime()) && expiry.getTime() > Date.now();
        return json({
          active,
          status: active ? "active" : (record.is_active !== 1 ? "cancelled" : "expired"),
          expires_at: record.expires_at
        });
      } catch {
        return json({ error: "Could not check subscription status" }, 500);
      }
    }

    if (request.method === "GET" && path === "/owner") {
      const html = String.raw`<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#101810"><title>ALMASIH | لوحة المالك</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#090909;color:#f4efe5;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;padding:20px}
main{max-width:760px;margin:auto}.brand{color:#c9a45b;letter-spacing:2px;font-weight:900}.panel{background:linear-gradient(145deg,#171411,#0e0d0b);border:1px solid #594522;border-radius:16px;padding:18px;margin:14px 0;box-shadow:0 8px 24px #0006}
h1{font-size:25px;margin:8px 0;color:#f6edda}h2{font-size:18px;margin:0 0 14px;color:#d7b56d}
input,textarea,button{font:inherit;width:100%;padding:12px;margin:6px 0;border-radius:10px;border:1px solid #5a4828;background:#0a0908;color:#fff}
button{background:linear-gradient(135deg,#d8b66c,#987033);color:#100d08;border:0;font-weight:900;cursor:pointer}button.secondary{background:#302719;color:#ead7ad;border:1px solid #6b542e}button.danger{background:#643a35;color:#fff}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:8px}.muted{color:#b9b0a0;font-size:13px}.item{padding:12px;border:1px solid #514126;border-radius:10px;margin:8px 0;overflow-wrap:anywhere;background:#0d0c0a}.hidden{display:none}.status{white-space:pre-wrap;color:#d7b56d;margin:10px 0}
.developer{margin:18px 0 8px;padding:18px;text-align:center;background:#11100e;border:1px solid #66502b;border-radius:16px}.developer small{display:block;color:#c9a45b;letter-spacing:2px;font-weight:800}.developer strong{display:block;margin:7px 0;color:#f5ead3;font-size:17px}.socials{display:flex;gap:10px;margin-top:14px}.socials a{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:7px;padding:12px 5px;border:1px solid #66502b;border-radius:11px;color:#d7b56d;text-decoration:none;font-size:12px;font-weight:800}.socials svg{width:21px;height:21px;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
@media(max-width:520px){.grid{grid-template-columns:1fr}body{padding:12px}.socials{gap:7px}}
</style></head>
<body><main><div class="brand">✝ ALMASIH SYSTEM</div><h1>لوحة إدارة المالك</h1>
<p class="muted">أدخل مفتاح المالك. لن يتم حفظه في التخزين الدائم.</p>
<section class="panel"><h2>تسجيل دخول المالك</h2><input id="token" type="password" autocomplete="off" placeholder="مفتاح المالك"><button id="login">دخول</button><button id="logout" class="secondary hidden">تسجيل خروج</button><div id="status" class="status"></div></section>
<div id="dashboard" class="hidden">
<section class="panel"><h2>إنشاء رمز اشتراك</h2><label>مدة الاشتراك بالأيام</label><input id="days" type="number" min="1" max="3650" value="30"><button id="createInvite">إنشاء رمز دعوة</button><div id="newInvite" class="status"></div></section>
<section class="panel"><h2>إضافة تطبيق إلى المتجر</h2><input id="appName" placeholder="اسم التطبيق"><input id="appVersion" placeholder="الإصدار"><textarea id="appDescription" placeholder="وصف التطبيق"></textarea><input id="iconUrl" type="url" placeholder="رابط الأيقونة HTTPS (اختياري)"><input id="ipaUrl" type="url" placeholder="رابط ملف IPA HTTPS"><button id="addApp">إضافة التطبيق</button></section>
<section class="panel"><h2>التطبيقات المنشورة</h2><button id="refreshApps" class="secondary">تحديث القائمة</button><div id="apps"></div></section>
<section class="panel"><h2>الاشتراكات</h2><button id="refreshSubs" class="secondary">تحديث الاشتراكات</button><div id="subs"></div></section>
</div><section class="developer"><small>ALMASIH SYSTEM</small><strong>Ali Qassim (Sheen)</strong><span class="muted">تطوير وإشراف المتجر</span><div class="socials">
<a href="https://t.me/zye0p" target="_blank" rel="noopener noreferrer"><svg viewBox="0 0 24 24"><path d="m21 3-7.2 18-3.5-7.3L3 10.2 21 3Z"/><path d="m10.3 13.7 4.1-4.1"/></svg>Telegram</a>
<a href="https://www.instagram.com/0de.z?evlk=enJoaDE5ajUzanV4&amp;utm_source=qr" target="_blank" rel="noopener noreferrer"><svg viewBox="0 0 24 24"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><path d="M17.5 6.5h.01"/></svg>Instagram</a>
<a href="https://wa.me/_0de?s=p" target="_blank" rel="noopener noreferrer"><svg viewBox="0 0 24 24"><path d="M20 11.5a8 8 0 0 1-11.8 7L4 20l1.5-4.1A8 8 0 1 1 20 11.5Z"/><path d="M9 9c.5 2 2 3.5 4 4l1-1 2 1c-.5 2-2 2-3 2-3-1-5-3-6-6 0-1 0-2 2-3l1 2-1 1Z"/></svg>WhatsApp</a>
</div></section>
</main>
<script>
let ownerToken="";
const $=id=>document.getElementById(id);
const esc=s=>String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
function status(s){$("status").textContent=s}
async function api(path,method="GET",body){
 const r=await fetch(path,{method,headers:{"Authorization":"Bearer "+ownerToken,"Content-Type":"application/json"},body:body?JSON.stringify(body):undefined});
 let data={};try{data=await r.json()}catch{}
 if(!r.ok)throw new Error(data.error||("HTTP "+r.status));return data;
}
$("login").onclick=async()=>{
 ownerToken=$("token").value.trim();if(ownerToken.length<24){status("مفتاح المالك غير صالح.");ownerToken="";return}
 try{await api("/owner/apps");$("dashboard").classList.remove("hidden");$("logout").classList.remove("hidden");$("token").value="";status("تم تسجيل الدخول.");await Promise.all([loadApps(),loadSubs()]);}
 catch(e){ownerToken="";status("تعذر الدخول: "+e.message)}
};
$("logout").onclick=()=>{ownerToken="";$("dashboard").classList.add("hidden");$("logout").classList.add("hidden");status("تم تسجيل الخروج.")};
async function loadApps(){
 const d=await api("/owner/apps");$("apps").innerHTML=(d.apps||[]).map(a=>'<div class="item"><b>'+esc(a.name)+'</b> · '+esc(a.version)+'<p class="muted">'+esc(a.description)+'</p><p class="muted">رابط IPA: '+esc(a.ipa_url)+'</p><button class="danger" data-delete="'+esc(a.id)+'">حذف التطبيق</button></div>').join("")||'<p class="muted">لا توجد تطبيقات.</p>';
}
async function loadSubs(){
 const d=await api("/owner/subscriptions");$("subs").innerHTML=(d.subscriptions||[]).map(s=>'<div class="item"><b>'+esc(s.invite_code)+'</b><p class="muted">المدة: '+esc(s.duration_days)+' يوم · الحالة: '+(s.is_active===1?"فعال":"موقوف")+'</p><p class="muted">تاريخ الانتهاء: '+esc(s.expires_at||"لم يُفعّل بعد")+'</p><label>تعديل المدة بالأيام</label><input type="number" min="1" max="3650" value="'+esc(s.duration_days)+'" data-duration="'+esc(s.id)+'"><button data-save-sub="'+esc(s.id)+'">حفظ المدة</button><button class="'+(s.is_active===1?"danger":"secondary")+'" data-toggle-sub="'+esc(s.id)+'" data-active="'+(s.is_active===1?"1":"0")+'">'+(s.is_active===1?"إيقاف الاشتراك":"إعادة تفعيل الاشتراك")+'</button></div>').join("")||'<p class="muted">لا توجد اشتراكات.</p>';
}
$("createInvite").onclick=async()=>{try{const d=await api("/owner/invites","POST",{duration_days:Number($("days").value||30)});$("newInvite").textContent="رمز الدعوة: "+d.invite_code+" · "+d.duration_days+" يوم";await loadSubs()}catch(e){status(e.message)}};
$("addApp").onclick=async()=>{try{await api("/owner/apps","POST",{name:$("appName").value,version:$("appVersion").value,description:$("appDescription").value,icon_url:$("iconUrl").value,ipa_url:$("ipaUrl").value});status("تمت إضافة بيانات التطبيق.");$("appName").value="";$("appVersion").value="";$("appDescription").value="";$("iconUrl").value="";$("ipaUrl").value="";await loadApps()}catch(e){status(e.message)}};
$("refreshApps").onclick=()=>loadApps().catch(e=>status(e.message));
$("refreshSubs").onclick=()=>loadSubs().catch(e=>status(e.message));
$("apps").onclick=async e=>{const id=e.target?.dataset?.delete;if(!id)return;if(!confirm("حذف هذا التطبيق من قائمة المتجر؟"))return;try{await api("/owner/apps/"+id,"DELETE");await loadApps();status("تم حذف التطبيق.")}catch(err){status(err.message)}};
$("subs").onclick=async e=>{
 const saveId=e.target?.dataset?.saveSub;
 const toggleId=e.target?.dataset?.toggleSub;
 if(saveId){
  const field=$("subs").querySelector('[data-duration="'+saveId+'"]');
  const days=Number(field?.value);
  if(!Number.isInteger(days)||days<1||days>3650){status("أدخل مدة من 1 إلى 3650 يوماً.");return}
  if(!confirm("تأكيد تعديل مدة هذا الاشتراك؟"))return;
  try{await api("/owner/subscriptions/"+saveId,"PUT",{duration_days:days});await loadSubs();status("تم تحديث مدة الاشتراك.")}catch(err){status(err.message)}
 }
 if(toggleId){
  const active=e.target.dataset.active==="1";
  if(!confirm(active?"تأكيد إيقاف الاشتراك؟":"تأكيد إعادة تفعيل الاشتراك؟"))return;
  try{await api("/owner/subscriptions/"+toggleId,"PUT",{is_active:!active});await loadSubs();status("تم تحديث حالة الاشتراك.")}catch(err){status(err.message)}
 }
};
</script></body></html>`;
      return new Response(html, { headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" } });
    }

    if (path.startsWith("/owner/")) {
      const denied = await ownerRequired(request, env);
      if (denied) return denied;

      if (request.method === "POST" && path === "/owner/upload-ipa") {
        if (!env.GITHUB_TOKEN) {
          return json({ error: "GitHub release storage is not configured. Add the GITHUB_TOKEN secret." }, 503);
        }

        let form;
        try {
          form = await request.formData();
        } catch {
          return json({ error: "Invalid multipart upload." }, 400);
        }

        const file = form.get("file");
        if (!(file instanceof File) || !file.name.toLowerCase().endsWith(".ipa") || file.size < 1) {
          return json({ error: "Choose a valid IPA file." }, 400);
        }
        const maxUploadBytes = 40 * 1024 * 1024;
        if (file.size > maxUploadBytes) {
          return json({ error: "IPA files must be 40 MB or smaller." }, 413);
        }

        const repository = "aloshgamer9-cloud/ALMASIH-iOS";
        const tag = "almasih-ipa-" + crypto.randomUUID();
        const headers = {
          "Authorization": "Bearer " + env.GITHUB_TOKEN,
          "Accept": "application/vnd.github+json",
          "X-GitHub-Api-Version": "2022-11-28"
        };

        try {
          const releaseResponse = await fetch("https://api.github.com/repos/" + repository + "/releases", {
            method: "POST",
            headers: { ...headers, "Content-Type": "application/json" },
            body: JSON.stringify({
              tag_name: tag,
              name: "ALMASIH Store Upload " + tag,
              body: "Application package uploaded through the ALMASIH Store owner panel.",
              draft: true,
              prerelease: false
            })
          });
          const release = await releaseResponse.json();
          if (!releaseResponse.ok || !release.upload_url) {
            return json({ error: "Could not create GitHub release. Check GITHUB_TOKEN permissions." }, 502);
          }

          const uploadURL = release.upload_url.replace(/\{\?name,label\}$/, "") +
            "?name=" + encodeURIComponent(file.name);
          const uploadResponse = await fetch(uploadURL, {
            method: "POST",
            headers: {
              ...headers,
              "Content-Type": "application/octet-stream"
            },
            body: await file.arrayBuffer()
          });
          const asset = await uploadResponse.json();
          if (!uploadResponse.ok || !asset.browser_download_url) {
            return json({ error: "GitHub could not store the IPA file." }, 502);
          }

          const publishResponse = await fetch(
            "https://api.github.com/repos/" + repository + "/releases/" + release.id,
            {
              method: "PATCH",
              headers: { ...headers, "Content-Type": "application/json" },
              body: JSON.stringify({ draft: false })
            }
          );
          if (!publishResponse.ok) {
            return json({ error: "The IPA was uploaded but its release could not be published." }, 502);
          }

          return json({
            status: "uploaded",
            ipa_url: asset.browser_download_url,
            file_name: file.name,
            size: file.size,
            release_tag: tag
          }, 201);
        } catch {
          return json({ error: "IPA upload failed. Try again with a smaller file." }, 502);
        }
      }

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

      const subscriptionMatch = path.match(/^\/owner\/subscriptions\/([a-f0-9-]{36})$/i);
      if (request.method === "PUT" && subscriptionMatch) {
        let body;
        try {
          body = await readJson(request);
        } catch (error) {
          return json({ error: error.message }, 400);
        }

        const current = await env.DB.prepare(
          "SELECT id, duration_days, expires_at, is_active FROM subscriptions WHERE id = ?"
        ).bind(subscriptionMatch[1]).first();
        if (!current) return json({ error: "Subscription not found" }, 404);

        const duration = body.duration_days === undefined
          ? Number(current.duration_days)
          : Number(body.duration_days);
        const active = body.is_active === undefined
          ? Number(current.is_active)
          : (body.is_active === true || body.is_active === 1 ? 1 :
             (body.is_active === false || body.is_active === 0 ? 0 : -1));

        if (!Number.isInteger(duration) || duration < 1 || duration > 3650 || ![0, 1].includes(active)) {
          return json({ error: "Provide duration_days from 1 to 3650 and is_active as true or false" }, 400);
        }

        let expiresAt = current.expires_at;
        if (body.expires_at !== undefined) {
          if (body.expires_at === null || body.expires_at === "") {
            expiresAt = null;
          } else {
            const parsed = new Date(body.expires_at);
            if (!Number.isFinite(parsed.getTime())) {
              return json({ error: "expires_at must be a valid date or null" }, 400);
            }
            expiresAt = parsed.toISOString();
          }
        } else if (duration !== Number(current.duration_days) && current.expires_at) {
          const redemption = await env.DB.prepare(
            "SELECT activated_at FROM redemptions WHERE subscription_id = ?"
          ).bind(subscriptionMatch[1]).first();
          if (redemption?.activated_at) {
            const activatedAt = new Date(redemption.activated_at);
            expiresAt = new Date(activatedAt.getTime() + duration * 86400000).toISOString();
          }
        }

        try {
          await env.DB.prepare(
            "UPDATE subscriptions SET duration_days = ?, is_active = ?, expires_at = ? WHERE id = ?"
          ).bind(duration, active, expiresAt, subscriptionMatch[1]).run();

          if (expiresAt) {
            await env.DB.prepare(
              "UPDATE redemptions SET expires_at = ? WHERE subscription_id = ?"
            ).bind(expiresAt, subscriptionMatch[1]).run();
          }

          return json({
            status: "updated",
            id: subscriptionMatch[1],
            duration_days: duration,
            is_active: active,
            expires_at: expiresAt
          });
        } catch {
          return json({ error: "Could not update subscription" }, 500);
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

      const updateMatch = path.match(/^\/owner\/apps\/([a-f0-9-]{36})$/i);
      if (request.method === "PUT" && updateMatch) {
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
        try {
          const result = await env.DB.prepare(
            "UPDATE apps SET name = ?, version = ?, description = ?, icon_url = ?, ipa_url = ? WHERE id = ?"
          ).bind(name, version, description, iconUrl, ipaUrl, updateMatch[1]).run();
          return result.meta?.changes
            ? json({ status: "updated", id: updateMatch[1] })
            : json({ error: "App not found" }, 404);
        } catch {
          return json({ error: "Could not update app" }, 500);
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
