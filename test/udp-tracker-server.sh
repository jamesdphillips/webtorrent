set -eu
LIB_DIR=$PWD/lib
binary=$1
port=$2
peer_port=$3
info_sha=$4
log=$5
mode=${6-good}
. lib/native/datagram.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-udp-tracker-server.XXXXXXXX")
udp_pid= udp_reader=
trap 'udp_close; rm -rf "$work"' 0
trap 'exit 1' INT HUP TERM
udp_binary=$binary
udp_open "$work/socket" "$port"
printf ready > "$log.ready"
while udp_receive; do
    family=$(od -An -j1 -N1 -tu1 "$udp_dir/from" | tr -d ' ')
    size=$(wc -c < "$udp_dir/body")
    od -An -v -tu1 "$udp_dir/body" "$info_sha" > "$work/bytes"
    awk -v size="$size" -v family="$family" -v port="$peer_port" -v log_file="$work/log" \
        -f test/udp-tracker-server.awk "$work/bytes" > "$work/reply"
    cat "$work/log" >> "$log"
    [ "$mode" != quiet ] || continue
    if [ "$mode" = drop ] && [ ! -f "$work/dropped" ] && awk '$1=="announce" && $4>0 {ok=1} END{exit !ok}' "$work/log"; then
        : > "$work/dropped"
        continue
    fi
    if [ ! -f "$work/fault" ] && [ "$(cat "$work/log")" = connect ]; then
        case $mode in
            wrong-source|wrong-transaction)
                : > "$work/fault"
                awk -v size="$size" -v family="$family" -v port="$peer_port" -v log_file="$work/ignored-log" \
                    -v poison="$mode" -f test/udp-tracker-server.awk "$work/bytes" > "$work/bad"
                if [ "$mode" = wrong-source ]; then
                    target=$udp_dir/from
                    (
                        trap udp_close 0
                        udp_open "$work/rogue" 0
                        udp_timeout 100
                        udp_send "$target" "$work/bad"
                        status=0; udp_receive || status=$?
                        [ "$status" -eq 2 ]
                    )
                else udp_send "$udp_dir/from" "$work/bad"
                fi
                sleep 1 ;;
        esac
    fi
    udp_send "$udp_dir/from" "$work/reply"
done
