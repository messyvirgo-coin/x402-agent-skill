#!/usr/bin/env bash
# Read-only check of the live Messy Virgo x402 discovery document and unpaid 402 challenges.
# No private key is read. No payment is sent.
set -euo pipefail

DISCOVERY="https://api.messyvirgo.com/.well-known/x402"
BASE="https://api.messyvirgo.com"

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "FAIL missing command: $1" >&2; exit 1; }
}
need curl
need python3

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

echo "GET $DISCOVERY"
disc_code="$(curl -sS -m 30 -o "$tmpdir/discovery.json" -w '%{http_code}' "$DISCOVERY")"
if [[ "$disc_code" != "200" ]]; then
  echo "FAIL discovery HTTP $disc_code" >&2
  exit 1
fi
echo "discovery HTTP $disc_code"

python3 - "$tmpdir" "$BASE" <<'PY'
import base64, json, subprocess, sys
from pathlib import Path

tmpdir = Path(sys.argv[1])
base = sys.argv[2]
disc = json.loads((tmpdir / "discovery.json").read_text())

expected = {
    "https://api.messyvirgo.com/api/v1/paid/context/macros/latest": ("0.01", "10000"),
    "https://api.messyvirgo.com/api/v1/paid/context/news/latest": ("0.01", "10000"),
    "https://api.messyvirgo.com/api/v1/paid/context/narratives/trend": ("0.02", "20000"),
    "https://api.messyvirgo.com/api/v1/paid/token-due-diligence/scorecard": ("0.10", "100000"),
    "https://api.messyvirgo.com/api/v1/paid/token-due-diligence/compact": ("0.15", "150000"),
    "https://api.messyvirgo.com/api/v1/paid/token-due-diligence/report": ("0.50", "500000"),
    "https://api.messyvirgo.com/api/v1/paid/token-security/compact": ("0.10", "100000"),
}

def norm_price(value):
    return f"{float(value):.2f}"

if disc.get("x402Version") != 2:
    print(f"FAIL discovery x402Version {disc.get('x402Version')!r}", file=sys.stderr)
    sys.exit(1)

products = disc.get("products") or []
found = {}
for product in products:
    resource = product.get("resource")
    price = (product.get("price") or {}).get("amount")
    found[resource] = {
        "price": norm_price(price) if price is not None else None,
        "method": product.get("method"),
        "network": product.get("network"),
        "scheme": product.get("scheme"),
        "asset": product.get("asset"),
        "enabled": product.get("enabled"),
    }

missing = [url for url in expected if url not in found]
extra = [url for url in found if url not in expected]
if missing or extra:
    print("FAIL discovery product set changed", file=sys.stderr)
    if missing:
        print("  missing:", ", ".join(missing), file=sys.stderr)
    if extra:
        print("  extra:", ", ".join(extra), file=sys.stderr)
    sys.exit(1)

failed = False
print(f"{'HTTP':<6} {'product price':<14} {'402 price':<10} {'atomic':<8} route")
for url, (want_price, want_atomic) in expected.items():
    meta = found[url]
    if meta["method"] != "GET" or meta["network"] != "eip155:8453" or meta["scheme"] != "exact" or meta["asset"] != "USDC" or meta["enabled"] is not True:
        print(f"FAIL discovery metadata for {url}: {meta}", file=sys.stderr)
        failed = True
    if meta["price"] != want_price:
        print(f"FAIL discovery price {meta['price']} != {want_price} for {url}", file=sys.stderr)
        failed = True

    hdr_path = tmpdir / "headers.txt"
    body_path = tmpdir / "body.json"
    proc = subprocess.run(
        ["curl", "-sS", "-m", "30", "-D", str(hdr_path), "-o", str(body_path), "-w", "%{http_code}", url],
        check=False, capture_output=True, text=True,
    )
    code = proc.stdout.strip()
    if proc.returncode != 0 or code != "402":
        print(f"FAIL {url} HTTP {code or 'curl-error'}", file=sys.stderr)
        failed = True
        continue

    pay = None
    for line in hdr_path.read_text(errors="replace").splitlines():
        if line.lower().startswith("payment-required:"):
            pay = line.split(":", 1)[1].strip()
            break
    if not pay:
        print(f"FAIL {url} missing PAYMENT-REQUIRED", file=sys.stderr)
        failed = True
        continue

    try:
        decoded = json.loads(base64.b64decode(pay + "==="))
        accept = decoded["accepts"][0]
        atomic = str(accept.get("amount"))
        network = accept.get("network")
        scheme = accept.get("scheme")
        version = decoded.get("x402Version")
    except Exception as exc:
        print(f"FAIL {url} PAYMENT-REQUIRED decode: {exc}", file=sys.stderr)
        failed = True
        continue

    try:
        body = json.loads(body_path.read_text())
        details = body["detail"]["details"]
        body_price = norm_price(details.get("price_usd"))
        product_code = details.get("product_code")
    except Exception as exc:
        print(f"FAIL {url} body parse: {exc}", file=sys.stderr)
        failed = True
        continue

    if version != 2 or network != "eip155:8453" or scheme != "exact" or atomic != want_atomic or body_price != want_price:
        print(
            f"FAIL {url} challenge mismatch version={version} network={network} scheme={scheme} atomic={atomic} price={body_price}",
            file=sys.stderr,
        )
        failed = True
        continue

    path = url[len(base):]
    print(f"{code:<6} {meta['price']:<14} {body_price:<10} {atomic:<8} {product_code} {path}")

if failed:
    sys.exit(1)
print("PASS discovery and unpaid 402 challenges match the documented catalog")
PY
