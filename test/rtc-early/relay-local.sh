. "$ICE_ROOT/early-direct-local.sh"
if [ "${BROWSER_SIGNAL_ROLE-answer}" = offer ];then
 browser_local_open(){
  own_ufrag=$(openssl rand -hex 4);own_password=$(openssl rand -hex 16);own_tie=$(openssl rand -hex 8)
  "$peer_shell" "$ICE_ROOT/turn-base-worker.sh" "$root/base1" 127.0.0.1 65535 loopback "$$" "$udp_binary" "$EARLY_TURN_CONFIG" >"$root/base1.log" 2>&1 &child=$!
  jobs="$jobs $child";turn_limit=$(($(transport_now "$udp_binary")+15000))
  until [ -f "$root/base1/ready" ];do
   kill -0 "$child";[ "$(transport_now "$udp_binary")" -lt "$turn_limit" ];sleep .025
  done
  read -r endpoint <"$root/base1/endpoint"
  read -r candidate ignored ignored priority ignored <"$root/base1/host/candidate"
  printf '1 %s %s %s\n' "$endpoint" "$priority" "${candidate#candidate:}" >"$root/bases"
 }
fi
