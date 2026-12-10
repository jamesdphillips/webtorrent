# Explicit owned loopback, using the production UDP base owner.
browser_local_open(){
 own_ufrag=$(openssl rand -hex 4);own_password=$(openssl rand -hex 16);own_tie=$(openssl rand -hex 8)
 host=${RTC_EARLY_HOST-127.0.0.1}
 case $host in 127.0.0.1|::1) ;;*) return 1;;esac
 "$peer_shell" "$ICE_ROOT/base-worker.sh" "$root/base1" "$host" 0 loopback "$$" "$udp_binary" proxy >"$root/base1.log" 2>&1 &child=$!
 jobs="$jobs $child";local_limit=$(($(transport_now "$udp_binary")+5000))
 until [ -f "$root/base1/ready" ];do
  [ "$(transport_now "$udp_binary")" -lt "$local_limit" ];kill -0 "$child";sleep .01
 done
 read -r endpoint <"$root/base1/endpoint"
 port=$(printf '%s\n' "$endpoint"|cut -d: -f3)
 printf 'candidate:loopback 1 UDP 2130706431 %s %s typ host\n' "$host" "$port" >"$root/base1/host/candidate"
 printf '1 %s 2130706431 loopback\n' "$endpoint" >"$root/bases"
}
