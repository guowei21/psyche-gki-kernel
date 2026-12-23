#!/usr/bin/env bash
# Package the built kernel + modules into an AnyKernel3 flashable zip.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="${1:-$ROOT/artifacts}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
SRC="$ROOT/src"
WORK="$ROOT/ak3-build"

rm -rf "$WORK"
git clone --depth 1 https://github.com/osm0sis/AnyKernel3 "$WORK"
cp "$ROOT/ak3/anykernel.sh" "$WORK/anykernel.sh"
rm -f "$WORK/README.md"

MODS="$WORK/modules/vendor/lib/modules"
mkdir -p "$MODS"
tar -xzf "$OUT/modules.tar.gz" -C "$MODS"

KVER="$(modinfo -F vermagic "$MODS/$(ls "$MODS" | grep '\.ko$' | head -1)" | awk '{print $1}')"
echo "[*] kernel release: $KVER"

DEPDIR="$WORK/depdir/lib/modules/$KVER"
mkdir -p "$DEPDIR"
cp "$MODS"/*.ko "$DEPDIR/"
depmod -a -b "$WORK/depdir" "$KVER" 2>/dev/null || true
cp "$DEPDIR"/modules.dep "$DEPDIR"/modules.alias "$DEPDIR"/modules.softdep "$MODS/"
touch "$MODS/modules.order" "$MODS/modules.builtin"

python3 - "$MODS" <<'PY'
import sys, os
mods = sys.argv[1]
dep = {}
for line in open(os.path.join(mods, 'modules.dep')):
    line = line.strip()
    if not line:
        continue
    m, _, deps = line.partition(':')
    m = os.path.basename(m.strip())
    dep[m] = [os.path.basename(x) for x in deps.split()]
order, seen, vis = [], set(), set()
def visit(m):
    if m in seen or m in vis:
        return
    vis.add(m)
    for d in dep.get(m, []):
        visit(d)
    seen.add(m)
    order.append(m)
for m in dep:
    visit(m)
open(os.path.join(mods, 'modules.load'), 'w').write('\n'.join(x[:-3] for x in order) + '\n')
print('[+] modules.load entries:', len(order))
PY

cp "$SRC/out/Image" "$WORK/Image"

cd "$WORK"
ZIP="$ROOT/psyche-6.18.32-ksunext-droidspaces-AK3.zip"
rm -f "$ZIP"
zip -qr -9 "$ZIP" . -x '*.git*'
cp -f "$ZIP" "$OUT/"
ls -lh "$ZIP"
