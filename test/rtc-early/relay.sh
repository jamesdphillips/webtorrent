early_relay_prepare(){
 for file in "$project/test/turn-fixture-"*.sh;do ln -s "$file" "$work/runtime/${file##*/}";done
 rm "$work/runtime/turn-fixture-requests.sh"
 cp "$EARLY_ROOT/../turn-fixture-requests.sh" "$work/runtime/turn-fixture-requests.sh"
 mv "$work/runtime/browser-local.sh" "$work/runtime/early-direct-local.sh"
 cp "$EARLY_ROOT/relay-local.sh" "$work/runtime/browser-local.sh"
 mkdir "$work/turnserver" "$work/turnconfig"
 ln -s "$work/udp" "$work/turnserver/udp"
 TURN_FIXTURE_MODE=transport TURN_DF_TEST=support "$peer_shell" "$ICE_ROOT/turn-fixture-server.sh" "$work/turnserver" >"$work/turnserver.log" 2>&1 &turn_job=$!
 early_wait "$work/turnserver/ready" "$turn_job"
 od -An -v -tu1 "$work/turnserver/server-address"|awk -f "$ICE_ROOT/endpoint.awk" >"$work/turnconfig/server"
 printf user >"$work/turnconfig/username";printf pass >"$work/turnconfig/password"
 EARLY_TURN_CONFIG=$work/turnconfig;export EARLY_TURN_CONFIG
}
early_relay_prewarm(){
 b_port=$(printf '%s\n' "$b_endpoint"|cut -d: -f3)
 "$udp_binary" resolve 127.0.0.1 "$b_port" >"$work/b.address"
 printf '\027' >"$work/prewarm"
 ice_queue_send "$work/a/base1" "$work/b.address" "$work/prewarm"
 early_wait "$work/turnserver/permission" "$turn_job"
 early_wait "$work/b/base1/in/0" "$right"
 permission_address=$(cat "$work/turnserver/permission")
 [ "${permission_address%:*:*}" = '4:7f000001' ]
}
early_relay_close(){
 [ -f "$work/turnserver/deallocated" ]
 read -r selected_local selected_remote <"$work/a/selected"
 [ "$selected_local" = "$(cat "$work/turnserver/relay/endpoint")" ]
 : >"$work/turnserver/stop";wait "$turn_job";turn_job=
}
