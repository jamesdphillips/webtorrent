set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-extension-quotas.XXXXXXXX")
trap 'rm -rf "$work"' 0
mkdir -p "$work/src" "$work/lib/core" "$work/test" "$work/extensions/alpha" "$work/extensions/beta"
cp test/check-project-quotas.sh test/check-extension-quotas.sh "$work/test/"
source_max=$(sed -n 's/^source_total_max=//p' test/check-project-quotas.sh)
cd "$work"
git init -q
bytes() { awk -v size="$1" 'BEGIN{for(i=0;i<size;i++)printf "x"}'; }
passes() { dash test/check-project-quotas.sh > result || { cat result; exit 1; }; }
rejects() {
    if dash test/check-project-quotas.sh > result; then printf 'FAIL: %s\n' "$1" >&2; exit 1; fi
    grep -F "$2" result >/dev/null || { cat result; exit 1; }
}
bytes 4096 > src/main.sh
for extension in alpha beta; do
    i=1
    while [ "$i" -le 64 ];do
        bytes 4096 > "extensions/$extension/source$i.sh"
        bytes 4096 > "extensions/$extension/api$i.h"
        i=$((i+1))
    done
done
passes
grep -F 'source 4096 bytes; interfaces 0 bytes' result >/dev/null
bytes 1 > extensions/alpha/extra.sh
rejects 'source extension overflow' 'FAIL: extensions/alpha source:'
rm extensions/alpha/extra.sh
bytes 1 > extensions/alpha/extra.h
rejects 'interface extension overflow' 'FAIL: extensions/alpha interfaces:'
rm extensions/alpha/extra.h
printf x >> extensions/alpha/source1.sh
rejects 'extension source file bound' 'FAIL: extensions/alpha source file:'
bytes 4096 > extensions/alpha/source1.sh
printf x >> extensions/alpha/api1.h
rejects 'extension header file bound' 'FAIL: extensions/alpha interface file:'
bytes 4096 > extensions/alpha/api1.h
bytes 1 > extensions/unowned.sh
rejects 'unowned extension file' 'FAIL: extension files must belong'
rm extensions/unowned.sh
# Core libraries share one quota regardless of their directory names.
rm extensions/beta/*
i=0;remaining=$((source_max-4096))
while [ "$remaining" -gt 0 ]; do
    size=$remaining; [ "$size" -le 4096 ] || size=4096
    bytes "$size" > "lib/core/file$i.sh"
    i=$((i+1));remaining=$((remaining-size))
done
passes
mkdir lib/another-module
bytes 1 > lib/another-module/extra.sh
rejects 'new internal directory creates no allowance' 'FAIL: src/ + lib/:'
rm lib/another-module/extra.sh
printf 'PASS: 256 KiB extension budgets, separate headers, shared core, files, and ownership\n'
