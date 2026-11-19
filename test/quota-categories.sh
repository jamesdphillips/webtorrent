set -eu
cd "$(dirname "$0")/.."
quota_script=$PWD/test/check-project-quotas.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-quotas.XXXXXXXX")
trap 'rm -rf "$work"' 0
mkdir -p "$work/src" "$work/lib" "$work/test" "$work/doc"
cp "$quota_script" "$work/test/check-project-quotas.sh"
cp test/check-extension-quotas.sh "$work/test/check-extension-quotas.sh"
source_max=$(sed -n 's/^source_total_max=//p' "$quota_script")
chunks=$(((source_max+4095)/4096))
cd "$work"
git init -q
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
bytes() { awk -v size="$1" 'BEGIN { for (i=0; i<size; i++) printf "x" }'; }
passes() {
    dash test/check-project-quotas.sh > result || { cat result; fail "$1"; }
}
rejects() {
    if dash test/check-project-quotas.sh > result; then fail "$1"; fi
    grep -F "$2" result >/dev/null || { cat result; fail "$1"; }
}

# Both categories may fill their entire quota at the same time.
i=0
for suffix in h hh hpp hxx H d.ts d.mts d.cts pyi mli; do
    bytes 4096 > "src/api$i.$suffix"
    i=$((i + 1))
done
i=0
while [ "$i" -lt "$chunks" ]; do
    size=$((source_max-i*4096)); [ "$size" -le 4096 ] || size=4096
    bytes "$size" > "lib/source$i.sh"
    if [ "$i" -lt "$((chunks-10))" ]; then
        size=$((source_max-(i+10)*4096)); [ "$size" -le 4096 ] || size=4096
        bytes "$size" > "lib/api$i.h"
    fi
    i=$((i + 1))
done
passes 'independent source and interface quotas'
grep -F "source $source_max bytes; interfaces $source_max bytes" result >/dev/null ||
    fail 'interface classification'
bytes 1 > lib/extra.h
rejects 'interface total limit' 'FAIL: src/ + lib/ interfaces:'
rm lib/extra.h
printf x >> lib/api0.h
rejects 'lib interface file limit' 'FAIL: largest lib/ interface file:'
bytes 4096 > lib/api0.h
printf x >> src/api5.d.ts
rejects 'src interface file limit' 'FAIL: largest src/ interface file:'
bytes 4096 > src/api5.d.ts
bytes 1 > lib/extra.sh
rejects 'source total limit' 'FAIL: src/ + lib/:'
rm lib/extra.sh
printf x >> lib/source0.sh
rejects 'source file limit' 'FAIL: largest lib/ file:'

# Interfaces must not enlarge allowances based on implementation size.
rm src/* lib/*
bytes 1 > src/main.sh
bytes 4096 > src/api.h
bytes 5 > test/case.sh
rejects 'test allowance excludes interfaces' 'FAIL: test/:'
rm test/case.sh
bytes 3 > doc/notes.md
rejects 'doc allowance excludes interfaces' 'FAIL: doc/:'
rm doc/notes.md
passes 'small source with independent interfaces'
printf 'PASS: quota categories and limits\n'
