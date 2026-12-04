#!/usr/bin/env python3
"""Generate Canonical/generated/endpoint-matrix.md from the Xano mirror (read-only).

Usage: python3 generate-endpoint-matrix.py <xano-mirror-dir> <vault-dir>
Deterministic: same mirror commit -> same output. Never prints secrets: only
endpoint headers and a few keyword checks are read from each file.
Scope is inferred from the code and is not a substitute for reading the endpoint.
"""
import pathlib, re, subprocess, sys

mirror = pathlib.Path(sys.argv[1]).expanduser()
vault = pathlib.Path(sys.argv[2]).expanduser()
out = vault / "Canonical" / "generated" / "endpoint-matrix.md"

def commit():
    try:
        r = subprocess.run(["git", "-C", str(mirror), "log", "-1", "--format=%h %cd", "--date=format:%Y-%m-%d %H:%M"],
                           capture_output=True, text=True, check=True)
        return r.stdout.strip()
    except Exception:
        return "unknown"

rows = []
for f in sorted((mirror / "api").glob("*/*.xs")):
    t = f.read_text(encoding="utf-8", errors="replace")
    m = re.search(r'^query\s+"?([^"\s]+)"?\s+verb=(\w+)', t, re.M)
    if not m:
        continue
    path, verb = m.group(1), m.group(2)
    g = re.search(r'api_group\s*=\s*"([^"]+)"', t)
    group = g.group(1) if g else f.parent.name
    a = re.search(r'^\s*auth\s*=\s*"([^"]+)"', t, re.M)
    auth = a.group(1) if a else "none"
    disabled = re.search(r'external_access\s*=\s*false', t) is not None
    owner = "$auth.id" in t
    profile = "active_profile" in t
    parent = "PARENT_PROFILE_REQUIRED" in t
    if disabled:
        scope = "Disabled"
    elif auth == "none":
        scope = "Webhook (verified in stack)" if group == "webhooks" else "Public"
    elif owner:
        scope = "Owner" + (" + active profile" if profile else "") + (", parent only" if parent else "")
    else:
        scope = "Reference (any signed-in user)" + (", profile-gated" if profile else "")
    notes = []
    h = re.search(r'^\s*history\s*=\s*(\S+)', t, re.M)
    if h:
        notes.append("history " + h.group(1))
    n = len(re.findall(r'enforce_hidden_fields\s*=\s*false', t))
    if n:
        notes.append(f"{n}× hidden fields off")
    if re.search(r'input\s*\{\s*dblink', t):
        notes.append("dblink input")
    if re.search(r'chat_messages\s*:\s*\$[^\n]*\|push:', t):
        notes.append("appends to chat_messages")
    rows.append((group, path, verb, auth, scope, "; ".join(notes)))

app = [r for r in rows if r[0] == "app" and r[4] != "Disabled"]
lines = [
    "---",
    "type: reference",
    "title: endpoint-matrix",
    "project: tomale-rn-v1",
    "status: current",
    "owner: generated",
    "---",
    "",
    "# Endpoint matrix (generated)",
    "",
    f"Generated from the Xano mirror `tomale-xano` at commit {commit()} by `Project/Automation/generate-endpoint-matrix.py`. "
    "Do not edit: it is rewritten on every pipeline run. It is only as fresh as the last mirror pull. "
    "Scope is inferred from the code (`auth`, `$auth.id`, `active_profile`, `PARENT_PROFILE_REQUIRED`) and is not a substitute for reading the endpoint. "
    "Rules: [[security-model]] §1–2.",
    "",
    f"**{len(app)} `app` endpoints** reachable, {sum(1 for r in rows if r[4]=='Disabled')} disabled, "
    f"{sum(1 for r in rows if r[0]=='webhooks')} `webhooks`.",
    "",
    "| Group | Method | Path | Auth | Scope | Notes |",
    "|---|---|---|---|---|---|",
]
for g, p, v, a, s, n in sorted(rows, key=lambda r: (r[0], r[1], r[2])):
    lines.append(f"| `{g}` | {v} | `/{p}` | {a} | {s} | {n} |")
out.parent.mkdir(parents=True, exist_ok=True)
new = "\n".join(lines) + "\n"
if not out.exists() or out.read_text() != new:
    out.write_text(new)
    print(f"written: {len(rows)} endpoints")
else:
    print("unchanged")
