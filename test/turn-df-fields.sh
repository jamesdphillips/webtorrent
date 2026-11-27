set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LC_ALL
. "$ICE_ROOT/turn-helper.sh"
work=$(mktemp -d /tmp/webtorrent-turn-fields.XXXXXXXX)
trap 'rm -rf "$work"' 0
turn_dir=$work
encode(){
    turn_awk -v method=3 -v class=3 -v transaction=000102030405060708090a0b \
        -v integrity=no -f "$ICE_ROOT/turn-wire.awk" "$work/attributes" >"$work/packet"
}
for row in 001a:1 0000001a:1 001a001a:1 1a00:0 00001a00:0 0019:0;do
    printf '9 00000414\n10 %s\n' "${row%:*}" >"$work/attributes"
    encode;turn_fields "$work/packet" 3 >"$work/fields"
    turn_load_fields "$work/fields"
    [ "$turn_status:$turn_unknown_df" = "420:${row#*:}" ]
done
for value in '' 1a 001a00;do
    printf '9 00000414\n10 %s\n' "$value" >"$work/attributes"
    encode
    if turn_fields "$work/packet" 3 >"$work/fields";then exit 1;fi
done
printf '9 00000414\n26 00\n' >"$work/attributes";encode
if turn_fields "$work/packet" 3 >"$work/fields";then exit 1;fi
printf '9 00000414\n' >"$work/attributes";encode
turn_fields "$work/packet" 3 >"$work/fields";turn_load_fields "$work/fields"
[ "$turn_unknown_df" = 0 ]
. "$ICE_ROOT/turn-session.sh"
for arguments in 'peer payload 1' 'peer payload 2' 'peer payload 0 extra' 'peer';do
    set -- $arguments
    if turn_send "$@";then exit 1;fi
done
. "$LIB_DIR/native/datagram.sh"
awk 'BEGIN{for(i=1;i<=28;i++)printf "%c",(i==1?16:i==2?2:i)}' >"$work/address"
udp_df "$work/address" "$work/df"
udp_df "$work/df" "$work/again";cmp "$work/df" "$work/again"
udp_same_peer "$work/address" "$work/df"
od -An -v -tu1 "$work/address" "$work/df" | awk '
{for(i=1;i<=NF;i++)b[++n]=$i}
END{if(n!=56||b[29]!=b[1]+128)exit 1;for(i=2;i<=28;i++)if(b[i]!=b[i+28])exit 1}'
dd if="$work/address" bs=1 count=27 2>/dev/null >"$work/short"
if udp_df "$work/short" "$work/df";then exit 1;fi
printf 'PASS: TURN UNKNOWN-ATTRIBUTES uses aligned 16-bit entries, rejects bad lengths and clears capability hints\n'
