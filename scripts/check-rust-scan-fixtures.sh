#!/usr/bin/env bash
# check-rust-scan-fixtures.sh — verify the rust/* mechanical rules against
# scripts/testdata/rust-scan/.
#
# Runs scripts/scan.sh over the fixture directory and asserts, per file:
#   - bad.rs reports each of the four non-scoped rust rule ids
#   - vault.rs reports rust/persistence/atomic-replace-save
#   - good.rs and good/vault.rs report zero findings
#
# Exits 0 when every assertion holds, 1 otherwise. Runs in precommit so the
# fixtures and the rules cannot drift apart silently.

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TARGET="$ROOT/scripts/testdata/rust-scan"
OUT=$(mktemp)
trap 'rm -f "$OUT"' EXIT

# scan.sh exits non-zero when an error-severity rule matches (the MUST-level
# atomic-replace-save finding on vault.rs is expected), so capture the output
# and let the assertions decide.
bash "$ROOT/scripts/scan.sh" "$TARGET" --json=stream > "$OUT" 2>/dev/null || true

python3 - "$OUT" <<'PYEOF'
import json
import sys

expected = {
    "bad.rs": {
        "rust/lint/no-blanket-allow",
        "rust/path/preserve-native-path",
        "rust/process/check-exit-status",
        "rust/ui/no-blocking-io-in-frame",
    },
    "vault.rs": {"rust/persistence/atomic-replace-save"},
    "good.rs": set(),
    "good/vault.rs": set(),
}

found = {key: set() for key in expected}
for line in open(sys.argv[1], encoding="utf-8"):
    line = line.strip()
    if not line:
        continue
    item = json.loads(line)
    path = item.get("file", "")
    for key in expected:
        if path.endswith("scripts/testdata/rust-scan/" + key):
            found[key].add(item.get("ruleId", ""))

failed = False
for key, want in expected.items():
    got = found[key]
    if got != want:
        failed = True
        print(f"FAIL {key}: expected {sorted(want)}, got {sorted(got)}", file=sys.stderr)
    else:
        print(f"ok   {key}: {sorted(got) if got else '0 findings'}")

sys.exit(1 if failed else 0)
PYEOF
