set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-connect.XXXXXXXX")
trap 'rm -rf "$work"' 0
dht_port() { return 1; }
printf 01234567890123456789 > "$work/info-sha"
printf abcdefghijklmnopqrst > "$work/peer-id"
{ printf '\023BitTorrent protocol\000\000\000\000\000\020\000\000';cat "$work/info-sha" "$work/peer-id"; } > "$work/valid"
: > "$work/empty"
dd if="$work/valid" bs=1 count=12 2>/dev/null > "$work/partial"
cp "$work/valid" "$work/protocol-bad"
printf X | dd of="$work/protocol-bad" bs=1 seek=1 conv=notrunc 2>/dev/null
cp "$work/valid" "$work/hash-bad"
printf X | dd of="$work/hash-bad" bs=1 seek=28 conv=notrunc 2>/dev/null
# Feed real handshake validation through controlled transport endpoints.
peer_open() {
    printf '%s\n' "$peer_dial" >> "$work/calls"
    response=$fixture
    [ "$peer_dial" != utp ] || response=valid
    exec 3>"$work/request" 4<"$work/$response"
}
for fixture in empty partial protocol-bad hash-bad valid id-bad;do
    expected_id=-;peer_transport=auto;net=;read_child=
    if [ "$fixture" = id-bad ];then fixture=valid;expected_id=0000000000000000000000000000000000000000;fi
    : > "$work/calls"
    status=0;peer_connect extended || status=$?
    if [ "$fixture" = empty ];then
        [ "$status" -eq 0 ]
        printf 'tcp\nutp\n' > "$work/expected"
    else
        if [ "$fixture:$expected_id" = valid:- ];then [ "$status" -eq 0 ];else [ "$status" -ne 0 ];fi
        printf 'tcp\n' > "$work/expected"
    fi
    cmp "$work/expected" "$work/calls"
done
for peer_transport in tcp utp;do
    expected_id=-;fixture=empty;: > "$work/calls"
    status=0;peer_connect extended || status=$?
    if [ "$peer_transport" = tcp ];then [ "$status" -ne 0 ];else [ "$status" -eq 0 ];fi
    printf '%s\n' "$peer_transport" > "$work/expected"
    cmp "$work/expected" "$work/calls"
done
printf 'd4:infod6:lengthi0e4:name4:tiny12:piece lengthi16e6:pieces0:ee' > "$work/file.torrent"
for peer_transport in auto tcp utp;do
    dash bin/webtorrent info "$work/file.torrent" --transport "$peer_transport" > "$work/info"
    jq -e '.Name=="tiny"' "$work/info" >/dev/null
done
for bad in '' bogus TCP stream;do
    if dash bin/webtorrent info "$work/file.torrent" "--transport=$bad" > "$work/info" 2> "$work/error";then exit 1;fi
    [ ! -s "$work/info" ];grep 'invalid peer transport' "$work/error" >/dev/null
done
if dash bin/webtorrent info "$work/file.torrent" --transport > "$work/info" 2> "$work/error";then exit 1;fi
grep 'needs auto, tcp, or utp' "$work/error" >/dev/null
printf 'PASS: transport fallback only before handshake bytes; partial, protocol, hash and ID failures stay rejected\n'
