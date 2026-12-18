// Signs private S3 image keys via the AWS signer and returns {key: CloudFront signed URL}. Never throws: on any failure the failed keys are left out.
function "media/sign_keys" {
  input {
    text[] keys
  }

  stack {
    // Unique keys under images/, in chunks of 50 (the signer's limit)
    api.lambda {
      code = """
          const seen = {};
          const keys = [];
          for (const k of ($input.keys || [])) {
            if (typeof k === "string" && k.indexOf("images/") === 0 && !seen[k]) {
              seen[k] = true;
              keys.push(k);
            }
          }
          const chunks = [];
          for (let i = 0; i < keys.length; i += 50) chunks.push(keys.slice(i, i + 50));
          return chunks;
        """
      timeout = 10
    } as $chunks

    var $urls {
      value = {}
    }

    foreach ($chunks) {
      each as $chunk {
        api.lambda {
          code = """
              const crypto = require("crypto");
              const body = JSON.stringify({ keys: $var.chunk });
              const timestamp = Math.floor(Date.now() / 1000).toString();
              const signature = crypto.createHmac("sha256", $env.xano_to_signer_hmac).update(timestamp + "." + body, "utf8").digest("hex");
              return { body, timestamp, signature };
            """
          timeout = 10
        } as $signed_request

        try_catch {
          try {
            api.request {
              url = $env.image_signer_url
              method = "POST"
              params = $signed_request.body
              headers = [
                "Content-Type: application/json"
                "X-Tomale-Timestamp: " ~ $signed_request.timestamp
                "X-Tomale-Signature: " ~ $signed_request.signature
              ]

              timeout = 10
            } as $signer

            conditional {
              if ($signer.response.status == 200) {
                api.lambda {
                  code = """
                      const r = $var.signer.response.result;
                      const parsed = typeof r === "string" ? JSON.parse(r) : r;
                      const add = parsed && parsed.urls && typeof parsed.urls === "object" ? parsed.urls : {};
                      return Object.assign({}, $var.urls, add);
                    """
                  timeout = 10
                } as $merged

                var.update $urls {
                  value = $merged
                }
              }
            }
          }

          catch {
          }
        }
      }
    }
  }

  response = $urls
  history = 0

  test "empty input returns an empty object" {
    input = {keys: []}

    expect.to_equal ($response) {
      value = {}
    }
  }
}
