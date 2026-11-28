set -eu
cd "$(dirname "$0")/.."
original=$PWD
stage=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-prebuilt-test.XXXXXXXX")
trap 'rm -rf "$stage"' 0
trap 'exit 143' INT HUP TERM
mkdir -p "$stage/project space/data/native" "$stage/shims" "$stage/key"
cp -R lib src script test "$stage/project space/"
for target in datagram transport;do
 script/build-$target "$stage/project space/data/native/$target"
done
LIB_DIR=$stage/project\ space/lib;export LIB_DIR
work=$stage/key
. "$LIB_DIR/native/cache-key.sh"
source=$(native_source_key portable)
for target in datagram transport;do
 bundle=$stage/project\ space/data/native/$target
 printf '%s %s %s %s\n' "$source" "$(sw_vers -productVersion)" "$(uname -sm)" "$(native_digest "$bundle")" >"$bundle.meta"
done
cat >"$stage/shims/xcrun" <<'SHIM'
#!/bin/sh
printf called >>"$PREBUILT_SDK_CALLS"
exit 97
SHIM
chmod +x "$stage/shims/xcrun"
original_path=$PATH
PATH=$stage/shims:$PATH;export PATH
PREBUILT_SDK_CALLS=$stage/sdk-calls;export PREBUILT_SDK_CALLS
XDG_CACHE_HOME=$stage/empty-cache;export XDG_CACHE_HOME
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/native/build-transport.sh"
build_datagram "$stage/udp";build_transport "$stage/tls"
"$stage/udp" >"$stage/clock"
[ "$(wc -c <"$stage/clock")" -eq 8 ]
"$stage/tls" >"$stage/tls-clock"
[ "$(wc -c <"$stage/tls-clock")" -eq 8 ]
cmp "$stage/tls" "$stage/project space/data/native/transport"
# Use the bundled native transport for an actual mutual DTLS exchange.
"${PREBUILT_TEST_SHELL:-dash}" "$stage/project space/test/dtls-handshake.sh" >"$stage/dtls.log" 2>&1
bundle=$stage/project\ space/data/native/datagram
cp "$bundle" "$stage/program";cp "$bundle.meta" "$stage/meta"
reject() {
 printf preserved >"$stage/preserved"
 if build_datagram "$stage/preserved" >"$stage/out" 2>"$stage/error";then exit 1;fi
 grep 'incompatible or damaged' "$stage/error" >/dev/null
 [ "$(cat "$stage/preserved")" = preserved ]&&[ ! -s "$stage/out" ]
}
printf damaged >"$bundle";reject
cp "$stage/program" "$bundle";chmod -x "$bundle";reject;chmod +x "$bundle"
printf '\n' >>"$LIB_DIR/native/datagram.c";reject
cp "$original/lib/native/datagram.c" "$LIB_DIR/native/datagram.c"
for version in 99999.1 broken 1.2.3.4;do
 awk -v version="$version" '{$2=version;print}' "$stage/meta" >"$bundle.meta";reject
done
awk '{$4="wrong-arch";print}' "$stage/meta" >"$bundle.meta";reject
awk '{$3="wrong-os";print}' "$stage/meta" >"$bundle.meta";reject
awk '{$5="bad-hash";print}' "$stage/meta" >"$bundle.meta";reject
rm "$bundle.meta";reject
ln -s "$stage/meta" "$bundle.meta";reject;rm "$bundle.meta"
cp "$stage/meta" "$bundle.meta"
rm "$bundle";ln -s "$stage/program" "$bundle";reject;rm "$bundle"
cp "$stage/program" "$bundle";chmod +x "$bundle"
build_datagram "$stage/restored"
awk '{$2="1.0";print}' "$stage/meta" >"$bundle.meta"
build_datagram "$stage/older-minimum"
[ ! -e "$PREBUILT_SDK_CALLS" ]&&[ ! -e "$XDG_CACHE_HOME" ]
# A source checkout with shcc can recover from an invalid bundle.
ln -s "$original/../shcc-cli" "$stage/shcc-cli"
PATH=$original_path;export PATH
printf bad >"$bundle.meta"
build_datagram "$stage/rebuilt"
"$stage/rebuilt" >"$stage/rebuilt-clock"
[ "$(wc -c <"$stage/rebuilt-clock")" -eq 8 ]
printf 'PASS: verified prebuilts without compiler/SDK, real DTLS, relocation, corruption and compatibility rejection\n'
