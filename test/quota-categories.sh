set -eu
cd "$(dirname "$0")/.."
quota_script=$PWD/test/check-project-quotas.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-quotas.XXXXXXXX")
trap 'rm -rf "$work"' 0
mkdir -p "$work/src" "$work/lib/one" "$work/lib/two" "$work/test" "$work/doc"
cp "$quota_script" "$work/test/check-project-quotas.sh"
printf "module_quotas='cli src 4096\none lib/one 8192\ntwo lib/two 8192'\n" > "$work/test/module-quotas.sh"
cd "$work"
git init -q
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
bytes() { awk -v size="$1" 'BEGIN {for(i=0;i<size;i++)printf "x"}'; }
passes() { dash test/check-project-quotas.sh > result || { cat result; fail "$1"; }; }
rejects() {
    if dash test/check-project-quotas.sh > result; then fail "$1"; fi
    grep -F "$2" result >/dev/null || { cat result; fail "$1"; }
}
for module in one two; do
    bytes 4096 > "lib/$module/a.sh"; bytes 4096 > "lib/$module/b.sh"
done
# Exercise each interface extension independently from implementation budgets.
i=0
for suffix in h hh hpp hxx H d.ts d.mts d.cts pyi mli; do
    bytes 512 > "lib/one/api$i.$suffix"; i=$((i+1))
done
bytes 3072 > lib/one/rest.h
bytes 4096 > lib/two/a.h; bytes 4096 > lib/two/b.h
passes 'all modules and both categories may fill their own budgets'
grep -F 'one source 8192; interfaces 8192; quota 8192 each' result >/dev/null
bytes 1 > lib/one/extra.h
rejects 'interface budget' 'FAIL: one interfaces:'
rm lib/one/extra.h
# Space in another module cannot cover an overflow.
rm lib/two/b.sh
bytes 1 > lib/one/extra.sh
rejects 'independent module budgets' 'FAIL: one source:'
rm lib/one/extra.sh
printf x >> lib/one/a.sh
rejects 'source file size' 'FAIL: one source file:'
bytes 4096 > lib/one/a.sh
bytes 4097 > lib/one/rest.h
rejects 'interface file size' 'FAIL: one interface file:'
bytes 3072 > lib/one/rest.h
bytes 1 > lib/unassigned.sh
rejects 'unassigned root file' 'FAIL: source or interfaces outside declared modules'
rm lib/unassigned.sh
mkdir lib/extra; bytes 1 > lib/extra/api.h
rejects 'undeclared module' 'FAIL: source or interfaces outside declared modules'
rm lib/extra/api.h; rmdir lib/extra
# Headers cannot enlarge source-derived test and documentation allowances.
rm lib/one/* lib/two/*
bytes 1 > src/main.sh; bytes 4096 > src/api.h
bytes 5 > test/case.sh
rejects 'test allowance excludes headers' 'FAIL: test/:'
rm test/case.sh
bytes 3 > doc/notes.md
rejects 'doc allowance excludes headers' 'FAIL: doc/:'
rm doc/notes.md
passes 'small CLI with independent header budget'
printf "module_quotas='one lib/one 8192\nduplicate lib/one 8192'\n" > test/module-quotas.sh
rejects 'duplicate module roots' 'FAIL: repeated module root'
printf 'PASS: module ownership, independent quotas, header categories, file and ratio limits\n'
