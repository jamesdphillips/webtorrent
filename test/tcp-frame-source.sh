tcp_frame_reserve() {
    mkfifo "$work/reserve.in";exec 9<>"$work/reserve.in"
    set -- nc -l "$host" 0
    [ "$host" != ::1 ]||set -- nc -6 -l "$host" 0
    "$@" <"$work/reserve.in" >"$work/reserve.out" 9>&- &reserve=$!
    test_listen_port "$reserve" "$work/source-port";read -r source_port <"$work/source-port"
    stop_children "$reserve";reserve=;exec 9>&-
}
tcp_frame_source() {
    /usr/sbin/lsof -nP -a -p "$udp_pid" -iTCP -sTCP:ESTABLISHED -Fn >"$work/client-sockets"
    actual_source=$(awk -v host="$host" -v port="$port" '
    /^n/{
        gsub(/\[::ffff:/,"[");gsub(/\[/,"");gsub(/\]/,"")
        prefix="n"host":";suffix="->"host":"port
        if(index($0,prefix)!=1||substr($0,length($0)-length(suffix)+1)!=suffix)exit 1
        value=substr($0,length(prefix)+1,length($0)-length(prefix)-length(suffix))
        if(value!~/^[0-9]+$/||value<1||value>65535||value==9||++n>1)exit 1
        print value
    }END{if(n!=1)exit 1}' "$work/client-sockets")
    [ "$binding" != bound ]||[ "$actual_source" = "$source_port" ]
}
tcp_frame_invalid() {
    for invalid in '' bad -1 65536 100000;do
        if turn_stream_open "$work/invalid" "$work/server.address" "$host" "$port" tcp - tcp-frame.awk "$host" "$invalid";then return 1;fi
        [ ! -e "$work/invalid" ]
    done
    if turn_stream_open "$work/invalid" "$work/server.address" "$host" "$port" tcp - tcp-frame.awk '' 12345;then return 1;fi
    [ ! -e "$work/invalid" ]
}
