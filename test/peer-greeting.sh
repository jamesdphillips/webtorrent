set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "${PEER_HELLO_RUNTIME-$LIB_DIR/peer/hello.sh}"
base=$(mktemp -d /private/tmp/webtorrent-greeting.XXXXXXXX)
sender=;read_child=;net=;peer_poll=no;expected_id=-
trap 'stop_children "$sender";exec 9>&-;rm -rf "$base"' 0
trap 'exit 143' HUP INT TERM
dht_port(){ return 1; }
for mode in plain extended;do
 work=$base/$mode;mkdir "$work"
 printf 01234567890123456789 >"$work/info-sha"
 printf abcdefghijklmnopqrst >"$work/peer-id"
 : >"$work/map"
 {
  printf '\023BitTorrent protocol\000\000\000\000\000'
  if [ "$mode" = extended ];then printf '\020';else printf '\000';fi
  printf '\000\020'
 } >"$work/header"
 peer_header "$mode" >"$work/actual-header"
 cmp "$work/header" "$work/actual-header"
 cat "$work/header" "$work/info-sha" "$work/peer-id" >"$work/expected"
done
# A pipe consumer can run between header writes. Force that schedule.
peer_header(){
 dd if="$work/header" bs=1 count=13 2>/dev/null
 sleep .1
 dd if="$work/header" bs=1 skip=13 2>/dev/null
}
for mode in plain extended;do
 work=$base/$mode;mkfifo "$work/wire";exec 9<>"$work/wire"
 (
  exec 3>&9 4<"$work/expected" 9>&-
  peer_hello "$mode"
 ) >"$work/stdout" 2>"$work/stderr" &sender=$!
 dd bs=4096 count=1 <&9 >"$work/first" 2>/dev/null
 wait "$sender";sender=
 if ! cmp -s "$work/expected" "$work/first";then
  printf 'FAIL: greeting first write has %s bytes; expected 68\n' "$(wc -c <"$work/first")" >&2;exit 1
 fi
 exec 9>&-
done
work=$base/extended
rm "$work/peer-id"
if peer_greeting extended 3>"$work/rejected" 2>"$work/error";then exit 1;fi
[ ! -s "$work/rejected" ]
printf abcdefghijklmnopqrst >"$work/peer-id"
peer_header(){ printf BAD;return 1; }
if peer_greeting extended 3>"$work/rejected";then exit 1;fi
[ ! -s "$work/rejected" ]
printf 'PASS: exact plain/extended v2-capable handshakes reach the stream in one write despite slow header generation; preparation failures send no bytes\n'
