// Gateway callback for story page and cover images. Verified by HMAC (gateway_to_xano_hmac), idempotent by image_jobs_id + attempt.
query "image_jobs/result" verb=POST {
  api_group = "webhooks"

  input {
  }

  stack {
    util.get_raw_input {
      encoding = "none"
      exclude_middleware = false
    } as $raw

    var $headers {
      value = $env.$http_headers
    }

    // --- 1. Verify signature and timestamp, parse the body ---
    api.lambda {
      code = """
          const crypto = require("crypto");
          const raw = $var.raw;
          let ts = null;
          let sig = null;
          const take = (name, value) => {
            const n = String(name).trim().toLowerCase();
            if (n === "x-tomale-timestamp") ts = String(value).trim();
            if (n === "x-tomale-signature") sig = String(value).trim();
          };
          const h = $var.headers;
          if (Array.isArray(h)) {
            for (const line of h) {
              const s = String(line);
              const i = s.indexOf(":");
              if (i > 0) take(s.slice(0, i), s.slice(i + 1));
            }
          } else if (h && typeof h === "object") {
            for (const k of Object.keys(h)) take(k, Array.isArray(h[k]) ? h[k][0] : h[k]);
          }
          if (!ts || !sig || typeof raw !== "string") return { ok: false, code: "INVALID_SIGNATURE" };
          const t = Number(ts);
          const nowSecs = Math.floor(Date.now() / 1000);
          if (!Number.isFinite(t) || Math.abs(nowSecs - t) > 300) return { ok: false, code: "STALE_TIMESTAMP" };
          const expected = crypto.createHmac("sha256", $env.gateway_to_xano_hmac).update(ts + "." + raw, "utf8").digest("hex");
          const a = Buffer.from(expected, "utf8");
          const b = Buffer.from(sig.toLowerCase(), "utf8");
          if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return { ok: false, code: "INVALID_SIGNATURE" };
          let body = null;
          try {
            body = JSON.parse(raw);
          } catch (e) {
            return { ok: false, code: "VALIDATION_FAILED" };
          }
          if (!body || typeof body !== "object" || !Number.isInteger(body.image_jobs_id) || !Number.isInteger(body.attempt)) {
            return { ok: false, code: "VALIDATION_FAILED" };
          }
          return { ok: true, code: "ok", body: body };
        """
      timeout = 10
    } as $verify

    precondition ($verify.ok || $verify.code != "STALE_TIMESTAMP") {
      error_type = "unauthorized"
      error = "STALE_TIMESTAMP"
      payload = {code: "STALE_TIMESTAMP"}
    }

    precondition ($verify.ok || $verify.code != "VALIDATION_FAILED") {
      error_type = "badrequest"
      error = "VALIDATION_FAILED"
      payload = {code: "VALIDATION_FAILED"}
    }

    precondition ($verify.ok) {
      error_type = "unauthorized"
      error = "INVALID_SIGNATURE"
      payload = {code: "INVALID_SIGNATURE"}
    }

    // --- 2. Apply it (in a function, so nothing from the request leaks into the database edits) ---
    function.run "gateway/apply_image_result" {
      input = {callback: $verify.body}
    } as $applied
  }

  response = $applied
  history = 0
}
