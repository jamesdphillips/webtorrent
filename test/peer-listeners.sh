. ./test/listen-port.sh
# Publish ports only while their owned listeners hold them.
dash "$peer_server" 0 "$work/payload" 20000 "$first_subset" "$first_mode" "$barrier" "$work/last-port" 127.0.0.1 "$work/first-port" & first_server=$!
children="$children $first_server"
dash "$peer_server" 0 "$work/payload" 20000 "$last_subset" "$last_mode" "$barrier" "$work/first-port" "$last_host" "$work/last-port" & last_server=$!
children="$children $last_server"
first=$(test_wait_port "$first_server" "$work/first-port")
last=$(test_wait_port "$last_server" "$work/last-port")
{
    if [ "$last_host" = ::1 ];then
        printf 'd8:intervali60e5:peersld2:ip9:127.0.0.14:porti%seed2:ip3:::14:porti%seeee' "$first" "$last"
    else
    printf 'd8:intervali60e5:peers12:'
    awk -v first="$first" -v last="$last" 'BEGIN {
        printf "%c%c%c%c%c%c",127,0,0,1,int(first/256),first%256
        printf "%c%c%c%c%c%c",127,0,0,1,int(last/256),last%256
    }'
    printf e
    fi
} > "$work/tracker"
dash test/webseed-server.sh 0 "$work/tracker" '200 OK' "$work/tracker-port" & tracker_server=$!
children="$children $tracker_server"
port=$(test_wait_port "$tracker_server" "$work/tracker-port")
announce=http://127.0.0.1:$port/announce
{
    printf 'd8:announce%s:%s4:info' "${#announce}" "$announce"
    cat "$work/info"
    printf e
} > "$work/file.torrent"
