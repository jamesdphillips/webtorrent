set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/native/datagram.sh"
work=$(mktemp -d /tmp/webtorrent-datagram-df.XXXXXXXX)
udp_pid=;udp_reader=
clean() {
    result=$?;udp_close
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'DF files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
udp_binary=${UDP_DF_BINARY-$work/native}
[ -n "${UDP_DF_BINARY-}" ] || build_datagram "$udp_binary"
mtu=$(ifconfig lo0 | awk 'NR==1{for(i=1;i<NF;i++)if($i=="mtu")print $(i+1)}')
case $mtu in ''|*[!0-9]*) exit 1;;esac
size=$((mtu+256))
[ "$size" -le 65507 ] || { printf 'SKIP: loopback MTU too large for UDP DF size contrast\n';exit 0; }
awk -v n="$size" 'BEGIN{for(i=0;i<n;i++)printf "%c",i%256}' >"$work/large"
printf '\000\377DF\000' >"$work/small"
for host in 127.0.0.1 ::1;do
    "$udp_binary" resolve "$host" 0 >"$work/bind"
    udp_open "$work/$host" 0 "$work/bind"
    cp "$udp_dir/local" "$work/to"
    od -An -v -tu1 "$work/to" | awk '
        {for(i=1;i<=NF;i++)b[++n]=$i}
        END{b[1]+=128;for(i=1;i<=28;i++)printf "%c",b[i]}' >"$work/df"
    udp_timeout 2000;udp_send "$work/df" "$work/small";udp_receive
    cmp "$work/small" "$udp_dir/body";cmp "$work/to" "$udp_dir/from"
    udp_timeout 2000;udp_send "$work/to" "$work/large";udp_receive
    cmp "$work/large" "$udp_dir/body"
    udp_timeout 100;udp_send "$work/df" "$work/large"
    code=0;udp_receive || code=$?;[ "$code" -eq 2 ]
    # A dropped send must preserve the timeout tag and the next packet's flags.
    udp_timeout 2000;udp_send "$work/to" "$work/large";udp_receive
    cmp "$work/large" "$udp_dir/body"
    udp_timeout 2000;udp_send "$work/df" "$work/small";udp_receive
    cmp "$work/small" "$udp_dir/body"
    # The output-only descriptor flag is not accepted as a bind address.
    if "$udp_binary" bind <"$work/df" >"$work/rejected";then exit 1;fi
    [ ! -s "$work/rejected" ]
    udp_close
done
printf 'PASS: IPv4/IPv6 per-packet DF, exact binary/large UDP, dropped oversized sends, timeout tags and flag reset (loopback MTU %s, payload %s)\n' "$mtu" "$size"
