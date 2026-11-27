TCP_OWNER_EMBEDDED=yes;ICE_REQUIRE_CONSENT=yes;export ICE_REQUIRE_CONSENT
. test/tcp-owner-setup.sh
. test/tcp-owner-transfer.sh
. test/ice-tcp/agent-native-data.sh
native_open 1
TCP_TIME_OFFSET=$(transport_now "$udp_binary")
tcp_agent_addresses(){
 a_source=$(od -An -v -tu1 "$native/a$round/local.address"|awk -f "$ICE_ROOT/endpoint.awk")
 b_source=$(od -An -v -tu1 "$native/b$round/local.address"|awk -f "$ICE_ROOT/endpoint.awk")
}
tcp_agent_addresses
a_logical=$("$udp_binary" resolve "$host" 9|od -An -v -tu1|awk -f "$ICE_ROOT/endpoint.awk")
b_logical=$b_source
tcp_agent_native_clean(){ native_clean "$1"; }
tcp_agent_reopen(){ native_open 2;tcp_agent_addresses; }
tcp_agent_transfer(){
 case $1 in a) native_transfer "$native/b$round" "$native/a$round" "$2" stun||return 1;;
 b) native_transfer "$native/a$round" "$native/b$round" "$2" stun||return 1;;*) return 1;;esac
 cp "$native/received" "$3"||return 1
 printf '%s %s %s\n' "$round" "$1" "$(wc -c <"$2")" >>"$native/transferred"
}
tcp_agent_consent_note(){
 [ "$event" = TCP-CONSENT ]||return 0
 consent_base=$native/$1$round
 read -r ignored consent_state consent_expires ignored ignored ignored consent_serial ignored <"$root/output"
 [ "$consent_state" != SEND ]||return 0
 if [ "$consent_state" = active ];then
  expected=$a_serial;[ "$1" != b ]||expected=$b_serial
  check "$consent_serial" "$expected" 'native consent owner matches selected socket'
  : >"$consent_base/ice-valid"
  cp "$consent_base/peer.address" "$consent_base/consent-peer"
  printf '%s\n' "$consent_expires" >"$consent_base/consent-next"
  mv "$consent_base/consent-next" "$consent_base/consent-until"
 elif [ -f "$consent_base/ready" ];then
  printf '0\n' >"$consent_base/consent-next";mv "$consent_base/consent-next" "$consent_base/consent-until"
 fi
}
tcp_agent_native_finish(){
 native_close
 wait "$listener";listener=
 "$udp_binary" listen bind /bin/sh -c : <"$native/server.address"
 printf 'PASS: TCP controller frames crossed real %s sockets, observed EOF, reconnected and retained the second connection through restart\n' "$host"
}
