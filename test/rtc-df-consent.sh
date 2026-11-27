set -eu
cd "$(dirname "$0")/.."
LIB_DIR=${DF_CONSENT_LIB-$PWD/lib}
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/rtc/base-consent.sh"
work=$(mktemp -d /tmp/webtorrent-df-consent.XXXXXXXX)
trap 'rm -rf "$work"' 0
mode=${1-all};case $mode in all|consent) ;;*) exit 2;;esac
base=$work;udp_binary=unused;test_now=1000;checks=0
transport_now() { printf '%s\n' "$test_now"; }
: >"$base/consent-required"
check() { checks=$((checks+1));[ "$1" -eq 0 ] || { printf 'FAIL: DF consent %s\n' "$2" >&2;exit 1; }; }
mutate() {
    od -An -v -tu1 "$1" | awk -v at="$2" -v value="$3" '
        {for(i=1;i<=NF;i++)b[++n]=$i}
        END{if(n!=28)exit 1;b[at]=value;for(i=1;i<=28;i++)printf "%c",b[i]}' >"$4"
}
permit() {
    cat "$1" "$work/data" >"$base/sending";size=$(wc -c <"$base/sending")
    rc=0;base_permitted || rc=$?
    if [ "$2" = yes ];then check "$rc" "$3"
    else [ "$rc" -ne 0 ] || { printf 'FAIL: DF consent accepted %s\n' "$3" >&2;exit 1; };checks=$((checks+1));fi
}
printf '\027binary-payload\000' >"$work/data"
for family in 2 30;do
    awk -v f="$family" 'BEGIN{
        for(i=1;i<=28;i++)b[i]=0
        b[1]=(f==2?16:28);b[2]=f;b[3]=35;b[4]=40
        if(f==2){b[5]=127;b[8]=1}else b[24]=1
        for(i=1;i<=28;i++)printf "%c",b[i]
    }' >"$base/consent-peer"
    length=16;address=8;[ "$family" != 30 ] || { length=28;address=24; }
    mutate "$base/consent-peer" 1 "$((length+128))" "$work/df"
    if [ "$mode" = all ];then
        rc=0;udp_same_peer "$work/df" "$base/consent-peer" || rc=$?;check "$rc" 'DF endpoint identity'
        rc=0;udp_same_peer "$base/consent-peer" "$work/df" || rc=$?;check "$rc" 'symmetric DF identity'
    fi
    printf '2000\n' >"$base/consent-until"
    permit "$base/consent-peer" yes 'normal target'
    permit "$work/df" yes 'flagged target'
    for source in "$base/consent-peer" "$work/df";do
        mutate "$source" 4 41 "$work/other";permit "$work/other" no 'different port'
        mutate "$source" "$address" 2 "$work/other";permit "$work/other" no 'different address'
        if [ "$family" = 30 ];then
            mutate "$source" 25 1 "$work/other";permit "$work/other" no 'different IPv6 scope'
        fi
    done
    for until in 1000 0 bad;do
        printf '%s\n' "$until" >"$base/consent-until"
        permit "$base/consent-peer" no 'expired or malformed normal consent'
        permit "$work/df" no 'expired or malformed flagged consent'
    done
    awk 'BEGIN{printf "%c%c%c%c%c%c%c%c",0,1,0,0,33,18,164,66;for(i=1;i<=12;i++)printf "%c",0}' >"$work/data"
    permit "$work/df" yes 'existing STUN renewal exception'
    printf '\027binary-payload\000' >"$work/data"
done
printf 'PASS: DF metadata preserves consent target identity, port/address/scope checks, expiry and STUN renewal (%s checks)\n' "$checks"
