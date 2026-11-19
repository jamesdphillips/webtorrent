set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex-forward.XXXXXXXX")
trap 'rm -rf "$work"' 0
. "$LIB_DIR/pex/forward.sh"
pex_root=$work;peer_clock=$work/clock;private=0;pex_id=17;pex_due=0;sent=0
: > "$work/pex-sent"
transport_now() { cat "$work/actual-clock"; }
peer_extended() {
    [ "${reject-no}" != yes ] || return 1
    sent=$((sent+1));printf '%s\n' "$1" > "$work/id"
    cp "$2" "$work/update"
    printf '%s\n' "$(($(cat "$work/actual-clock")+50))" > "$work/actual-clock"
}
printf 'B 7f0000021ae2\n' > "$work/pex-live"
printf '1000\n' > "$peer_clock"
cp "$peer_clock" "$work/actual-clock"
pex_flush;[ "$sent" -eq 1 ] && [ "$(cat "$work/id")" -eq 17 ]
printf 'd5:added6:\177\000\000\002\032\342e' > "$work/expected"
cmp "$work/expected" "$work/update"
: > "$work/pex-live"
printf '61049\n' > "$peer_clock"
cp "$peer_clock" "$work/actual-clock"
pex_flush;[ "$sent" -eq 1 ]
# A stale/ahead shared clock cannot shorten the post-send minute.
printf '999999\n' > "$peer_clock"
pex_flush;[ "$sent" -eq 1 ]
printf '61050\n' > "$peer_clock"
cp "$peer_clock" "$work/actual-clock"
pex_id=23;pex_flush;[ "$sent" -eq 2 ] && [ "$(cat "$work/id")" -eq 23 ]
printf 'd7:dropped6:\177\000\000\002\032\342e' > "$work/expected"
cmp "$work/expected" "$work/update"
[ ! -s "$work/pex-sent" ]
printf 'B 7f0000021ae2\n' > "$work/pex-live"
printf '121100\n' > "$peer_clock"
cp "$peer_clock" "$work/actual-clock"
pex_id=0;pex_flush;[ "$sent" -eq 2 ]
pex_id=23;private=1;pex_flush;[ "$sent" -eq 2 ]
private=0;reject=yes
if pex_flush; then exit 1;fi
[ ! -s "$work/pex-sent" ] && [ "$pex_due" -eq 121100 ]
reject=no;pex_flush;[ "$sent" -eq 3 ]
# Native sockaddr byte positions, binary ports, and unsafe address exclusion.
for family in 2 30;do
    awk -v f="$family" 'BEGIN{
        for(i=1;i<=28;i++)a[i]=0;a[2]=f;a[3]=26;a[4]=225
        if(f==2){a[1]=16;a[5]=127;a[8]=1}else{a[1]=28;a[24]=1}
        for(i=1;i<=28;i++)printf "%d ",a[i]
    }' > "$work/address"
    awk -f lib/pex/contact.awk "$work/address" > "$work/compact"
    if [ "$family" -eq 2 ];then expected=7f0000011ae1;else expected=000000000000000000000000000000011ae1;fi
    [ "$(cat "$work/compact")" = "$expected" ]
    if [ "$family" -eq 2 ];then host=127.0.0.1;else host='[0:0:0:0:0:0:0:1]';fi
    [ "$(awk -v format=host -f lib/pex/contact.awk "$work/address")" = "$host" ]
    changed=$(awk -v port=6999 -f lib/pex/contact.awk "$work/address")
    [ "$changed" = "${expected%1ae1}1b57" ]
    mkdir -p "$work/utp/socket"
    awk '{for(i=1;i<=NF;i++)printf "%c",$i}' "$work/address" > "$work/utp/socket/to"
    peer_dial=utp;pex_fixed_port=6881;pex_listen=0;private=0
    pex_contact
    [ "$(cat "$work/contact")" = "$$ $expected" ]
done
for bad in unspecified multicast scoped link-local no-port short;do
    awk -v bad="$bad" 'BEGIN{
        for(i=1;i<=28;i++)a[i]=0;a[1]=28;a[2]=30;a[3]=26;a[4]=225;a[24]=1
        if(bad=="unspecified")a[24]=0
        if(bad=="multicast")a[9]=255
        if(bad=="scoped")a[25]=1
        if(bad=="link-local"){a[9]=254;a[10]=128}
        if(bad=="no-port")a[3]=a[4]=0
        for(i=1;i<=(bad=="short"?27:28);i++)printf "%d ",a[i]
    }' > "$work/address"
    if awk -f lib/pex/contact.awk "$work/address" > "$work/compact";then exit 1;fi
    [ ! -s "$work/compact" ]
done
printf 'PASS: PEX minute deadline, changed/disabled IDs, private exclusion, send failure, socket contacts\n'
