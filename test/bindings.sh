set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-bindings.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
PATH=$PWD/bin:$PATH;export PATH
webtorrent --help > "$work/help"
if grep -i build "$work/help";then exit 1;fi
{ printf 'd4:infod6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
  printf hi | openssl dgst -sha1 -binary;printf ee; } > "$work/a torrent.torrent"
webtorrent info "$work/a torrent.torrent" > "$work/info"
jq -e '.Name=="tiny" and .TotalLength==2' "$work/info" >/dev/null
script/info-webtorrent "$work/a torrent.torrent" > "$work/direct"
cmp "$work/info" "$work/direct"
for shell in dash /bin/sh;do
    "$shell" bin/webtorrent info "$work/a torrent.torrent" --no-dht > "$work/shell"
    cmp "$work/info" "$work/shell"
    "$shell" script/info-webtorrent "$work/a torrent.torrent" > "$work/shell"
    cmp "$work/info" "$work/shell"
done
if webtorrent download "$work/a torrent.torrent" --bogus > "$work/out" 2> "$work/error";then exit 1;fi
grep 'unknown option: --bogus' "$work/error" >/dev/null
[ ! -s "$work/out" ]
# An unadvertised object/verb binding proves lookup and exact argument forwarding.
mkdir -p "$work/project/bin" "$work/project/src" "$work/project/script"
cp bin/webtorrent "$work/project/bin/"
cp src/webtorrent.sh "$work/project/src/"
cat > "$work/project/src/capture.sh" <<'CAPTURE'
printf '%s\000' "$@" > "$BINDING_CAPTURE"
CAPTURE
for verb in peek download;do
    cat > "$work/project/script/$verb-webtorrent" <<'BINDING'
#!/bin/sh
SRC_DIR=$(CDPATH= cd -P -- "$(dirname -- "$0")/../src" && pwd) || exit 1
. "$SRC_DIR/capture.sh"
BINDING
    chmod +x "$work/project/script/$verb-webtorrent"
done
BINDING_CAPTURE=$work/actual;export BINDING_CAPTURE
"$work/project/bin/webtorrent" peek 'sp ace' '' '-q'
printf '%s\000' 'sp ace' '' '-q' > "$work/expected"
cmp "$work/expected" "$work/actual"
"$work/project/bin/webtorrent" 'a.torrent' '--option'
printf '%s\000' 'a.torrent' '--option' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ "$(find bin -type f -perm -0100 | wc -l)" -eq 1 ]
printf 'PASS: PATH entry, internal verb-object lookup, direct binding, default download, exact arguments and no advertised build command\n'
