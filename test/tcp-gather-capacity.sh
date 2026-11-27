. ./test/tcp-owner-transfer.sh
client_open 1;client1=$client
native_wait "$listener_base/connections/1/ready" "$listener"
: >"$listener_base/connections/1/ice-valid"
client_open 2;client2=$client
native_wait "$listener_base/connections/2/ready" "$listener"
: >"$listener_base/connections/2/ice-valid"
client_open 3;client3=$client
sleep .1
check "$(find "$listener_base/connections" -mindepth 1 -maxdepth 1 -type d|wc -l|tr -d ' ')" 2 'bounded connection records'
check "$(test -d "$listener_base/connections/3"&&printf yes||printf no)" no 'capacity blocks third acceptance'
printf '\000\001\002\377\012\015' >"$root/message"
for number in 1 2;do
 connection=$listener_base/connections/$number
 cmp "$root/client$number/local.address" "$connection/peer.address"
 native_transfer "$root/client$number" "$connection" "$root/message" stun
 native_transfer "$connection" "$root/client$number" "$root/message" stun
 checks=$((checks+3))
done
: >"$root/client1/stop";client_wait "$client1"
native_wait "$listener_base/connections/1/reaped" "$listener"
check "$(cat "$listener_base/connections/1/owner.status")" 0 'peer EOF owner result'
sleep .1
check "$(test -d "$listener_base/connections/3"&&printf yes||printf no)" no 'closed record awaits controller acknowledgment'
rm -rf "$listener_base/connections/1"
native_wait "$listener_base/connections/3/ready" "$listener"
cmp "$root/client3/local.address" "$listener_base/connections/3/peer.address";checks=$((checks+1))
native_wait "$listener_base/connections/3/auth-expired" "$listener"
native_wait "$listener_base/connections/3/reaped" "$listener"
check "$(cat "$listener_base/connections/3/owner.status")" 1 'unauthenticated owner expired'
check "$(cat "$listener_base/connections/3/reaped")" 1 'listener reaped failed owner'
kill -0 "$listener";checks=$((checks+1))
native_wait "$root/client3/owner.status" "$client3"
client_wait "$client3"
: >"$root/client2/stop";client_wait "$client2"
native_wait "$listener_base/connections/2/reaped" "$listener"
check "$(cat "$listener_base/connections/2/owner.status")" 0 'other owner survived expiry'
clients=
: >"$listener_base/stop";wait "$listener";jobs=
"$udp_binary" listen bind /bin/sh -c : <"$listener_base/host/address"
checks=$((checks+1))
