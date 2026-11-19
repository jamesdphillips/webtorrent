set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex.XXXXXXXX")
trap 'rm -rf "$work"' 0
source=A; initial=1; old=7
: > "$work/state"
decode() {
    od -An -v -tu1 "$work/frame" > "$work/bytes"
    awk -v old_id="$old" -v initial="$initial" -v source="$source" \
        -v port_file="$work/port" \
        -v state="$work/state" -v next_state="$work/next" \
        -f lib/core/bencode.awk -f lib/pex/wire.awk "$work/bytes" > "$work/id"
}
packet() { printf '\024\002'; }
v4() { printf '\177\000\000\001\032\341'; }
v6() { awk 'BEGIN{for(i=0;i<15;i++)printf "%c",0;printf "%c%c%c",1,26,226}'; }
printf '\024\000d1:md6:ut_pexi17eee' > "$work/frame"
decode; [ "$(cat "$work/id")" = 17 ]
printf '\024\000d1:md6:ut_pexi0eee' > "$work/frame"
decode; [ "$(cat "$work/id")" = 0 ]
printf '\024\000d1:mdee' > "$work/frame"
decode; [ "$(cat "$work/id")" = 7 ]
printf '\024\000d1:pi6881ee' > "$work/frame"
decode;[ "$(cat "$work/port")" -eq 6881 ]
printf '\024\000d1:mdee' > "$work/frame"
decode;[ "$(cat "$work/port")" -eq 6881 ]
printf '\024\000d1:pi0ee' > "$work/frame"
decode;[ "$(cat "$work/port")" -eq 0 ]
{ packet; printf d5:added6:; v4; printf '7:added.f1:'; printf '\022'; printf '6:added618:'; v6; printf e; } > "$work/frame"
decode; mv "$work/next" "$work/state"
grep '^A 127.0.0.1 6881 18$' "$work/state" >/dev/null
grep '^A 0:0:0:0:0:0:0:1 6882 0$' "$work/state" >/dev/null
source=B
decode; mv "$work/next" "$work/state"
source=A
{ packet; printf d7:dropped6:; v4; printf e; } > "$work/frame"
decode; mv "$work/next" "$work/state"
if grep '^A 127.0.0.1 ' "$work/state" >/dev/null; then exit 1; fi
grep '^B 127.0.0.1 ' "$work/state" >/dev/null
cp "$work/state" "$work/before"
for bad in flags orphan width duplicate overlap missing map-id map-collision port-range port-type port-negative trailing count; do
    {
        case $bad in
            map-id) printf '\024\000d1:md6:ut_pexi256eee' ;;
            map-collision) printf '\024\000d1:md11:ut_metadatai3e6:ut_pexi3eee' ;;
            port-range) printf '\024\000d1:pi65536ee' ;;
            port-type) printf '\024\000d1:p1:xe' ;;
            port-negative) printf '\024\000d1:pi-1ee' ;;
            flags) packet; printf d5:added6:;v4;printf '7:added.f0:e' ;;
            orphan) packet;printf 'd7:added.f1:x7:dropped0:e' ;;
            width) packet;printf d5:added1:xe ;;
            duplicate) packet;printf d5:added12:;v4;v4;printf e ;;
            overlap) packet;printf d5:added6:;v4;printf 7:dropped6:;v4;printf e ;;
            missing) packet;printf de ;;
            trailing) packet;printf d5:added0:ee ;;
            count) packet;printf d5:added306:;awk 'BEGIN{for(i=1;i<=51;i++)printf "%c%c%c%c%c%c",127,0,0,i,1,1}';printf e ;;
        esac
    } > "$work/frame"
    initial=0
    if decode 2> "$work/error"; then printf 'FAIL: accepted PEX %s\n' "$bad" >&2; exit 1; fi
    cmp "$work/before" "$work/state"
done
old=0
printf '\024\002nonsense' > "$work/frame"
decode; [ "$(cat "$work/id")" = 0 ]
old=7;initial=1
{ packet;printf d5:added1500:;awk 'BEGIN{for(i=1;i<=250;i++)printf "%c%c%c%c%c%c",10,1,1,i,1,1}';printf e; } > "$work/frame"
source=C;decode;mv "$work/next" "$work/state"
[ "$(wc -l < "$work/state")" -eq 253 ]
source=D;decode;mv "$work/next" "$work/state"
[ "$(wc -l < "$work/state")" -eq 256 ]
LIB_DIR=$PWD/lib
. ./lib/pex/client.sh
private=0
rm -f "$work/pex-seen"
awk 'BEGIN{for(s=1;s<=5;s++)for(i=1;i<=20;i++)print "peer-" s,"10." s "." i ".1",6881,0}' > "$work/pex-state"
pex_next
[ "$(wc -l < "$work/peers")" -eq 64 ]
awk '{n[$1]++}END{for(s in n)if(n[s]>16)exit 1}' "$work/pex-seen"
if pex_next; then exit 1; fi
private=1;rm "$work/pex-seen"
if pex_next; then exit 1; fi
printf 'PASS: PEX negotiation, IPv4/IPv6, flags, source drops, update bounds, malformed rejection\n'
