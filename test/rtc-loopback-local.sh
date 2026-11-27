browser_loopback_udp() {
    own_ufrag=$(openssl rand -hex 4);own_password=$(openssl rand -hex 16);own_tie=$(openssl rand -hex 8)
    "$peer_shell" "$ICE_ROOT/base-worker.sh" "$root/base1" 127.0.0.1 0 loopback "$$" "$udp_binary" proxy >"$root/base1.log" 2>&1 &child=$!
    jobs="$jobs $child";tries=0
    until [ -f "$root/base1/ready" ];do tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$child";sleep .01;done
    read -r endpoint <"$root/base1/endpoint"
    case $endpoint in 4:7f000001:*:0) ;;*) return 1;;esac
    port=$(printf '%s\n' "$endpoint" | cut -d: -f3)
    printf 'candidate:loopback 1 UDP 2130706431 127.0.0.1 %s typ host\n' "$port" >"$root/base1/host/candidate"
    printf '1 %s 2130706431 loopback\n' "$endpoint" >"$root/bases"
}
browser_local_open(){ browser_loopback_udp; }
