browser_server_bind() {
    server_tries=0
    while :;do
        /usr/sbin/lsof -nP -a -p "$client" -iUDP -Fn >"$root/server.sockets" 2>/dev/null || :
        server_port=$(awk '
            /^n/{if($0!~/^n127[.]0[.]0[.]1:[0-9]+$/)exit 1;sub(/^.*:/,"");if($0<1||$0>65535)exit 1;port=$0}
            END{if(port)print port}
        ' "$root/server.sockets") || return 1
        if [ -n "$server_port" ];then
            "$udp_binary" resolve 127.0.0.1 "$server_port" >"$root/proxy-peer"
            : >"$root/dtls-server-bound";return
        fi
        kill -0 "$client" 2>/dev/null || return 1
        server_tries=$((server_tries+1));[ "$server_tries" -lt 100 ] || return 1;sleep .01
    done
}
