set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-cache-test.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkdir -p "$work/project" "$work/shcc-cli/bin" "$work/shcc-cli/src" "$work/shcc-cli/lib" "$work/shcc-cli/include"
cp -R lib "$work/project/lib"
cat > "$work/shcc-cli/bin/cc" <<'COMPILER'
#!/bin/sh
printf 'build\n' >> "$NATIVE_TEST_COUNT"
[ "${NATIVE_TEST_FAIL-no}" != yes ] || exit 1
while [ "$#" -gt 0 ];do
    if [ "$1" = -o ];then shift;cat > "$1" <<'PROGRAM'
#!/bin/sh
printf '%s\n' native-cache-proof
PROGRAM
        chmod +x "$1";exit;fi
    shift
done
exit 1
COMPILER
chmod +x "$work/shcc-cli/bin/cc"
LIB_DIR=$work/project/lib;export LIB_DIR
. "$LIB_DIR/native/build-datagram.sh"
XDG_CACHE_HOME=$work/cache;NATIVE_TEST_COUNT=$work/count
export XDG_CACHE_HOME NATIVE_TEST_COUNT
build_datagram "$work/first" > "$work/out"
[ ! -s "$work/out" ];[ "$(wc -l < "$work/count")" -eq 1 ]
[ "$("$work/first")" = native-cache-proof ]
build_datagram "$work/second"
cmp "$work/first" "$work/second";[ "$(wc -l < "$work/count")" -eq 1 ]
# Relocation preserves a content-based key.
mkdir "$work/another project";cp -R "$LIB_DIR" "$work/another project/lib"
LIB_DIR=$work/another\ project/lib
build_datagram "$work/third";[ "$(wc -l < "$work/count")" -eq 1 ]
# A valid cache remains usable after removing the compiler.
mv "$work/shcc-cli/bin/cc" "$work/compiler"
build_datagram "$work/fourth";cmp "$work/first" "$work/fourth"
cp "$LIB_DIR/native/datagram.c" "$work/source"
printf '\n/* no compiler */\n' >> "$LIB_DIR/native/datagram.c"
if build_datagram "$work/unavailable" > "$work/out" 2> "$work/error";then exit 1;fi
grep 'initial native build needs' "$work/error" >/dev/null
cp "$work/source" "$LIB_DIR/native/datagram.c"
mv "$work/compiler" "$work/shcc-cli/bin/cc"
index=$(find "$XDG_CACHE_HOME" -type l)
cached=$(readlink "$index")
chmod u+w "${index%/*}/$cached";printf broken > "${index%/*}/$cached"
build_datagram "$work/repaired"
cmp "$work/first" "$work/repaired";[ "$(wc -l < "$work/count")" -eq 2 ]
index=$(find "$XDG_CACHE_HOME" -type l);cached=$(readlink "$index")
chmod a-x "${index%/*}/$cached"
build_datagram "$work/permissions";[ "$(wc -l < "$work/count")" -eq 3 ]
printf '\n# new compiler\n' >> "$work/shcc-cli/bin/cc"
build_datagram "$work/compiler-change";[ "$(wc -l < "$work/count")" -eq 4 ]
printf '\n/* native input change */\n' >> "$LIB_DIR/native/datagram.c"
NATIVE_TEST_FAIL=yes;export NATIVE_TEST_FAIL
printf preserved > "$work/preserved"
if build_datagram "$work/preserved";then exit 1;fi
[ "$(cat "$work/preserved")" = preserved ]
NATIVE_TEST_FAIL=no;export NATIVE_TEST_FAIL
# Concurrent misses publish complete verified artifacts and leave a usable index.
build_datagram "$work/a" & a=$!
build_datagram "$work/b" & b=$!
wait "$a";wait "$b";cmp "$work/a" "$work/b"
before=$(wc -l < "$work/count")
build_datagram "$work/warm";[ "$(wc -l < "$work/count")" -eq "$before" ]
[ -z "$(find "$XDG_CACHE_HOME" -name '.publish.*' -print)" ]
printf 'PASS: native cache reuse, relocation, missing compiler, corruption repair, source/compiler invalidation, failure preservation and concurrent publication\n'
