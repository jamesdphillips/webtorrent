accepted(){
 ice_write_hex "$2" >"$work/unsigned"||return 1
 ice_seal "$1" <"$work/unsigned" >"$work/sealed"||return 1
 if [ "${TCP_AGENT_NATIVE-no}" = yes ]&&[ "${TCP_PACKET_BYPASS-no}" != yes ];then
  tcp_agent_transfer "$dest" "$work/sealed" "$work/received"||return 1
  ice_auth "$1" <"$work/received" >"$work/authenticated"||return 1
 else ice_auth "$1" <"$work/sealed" >"$work/authenticated"||return 1;fi
 ice_hex_file "$work/authenticated"
}
request(){
 dest=$1;at=$2;unsigned=$3;key=$4;command=${5-tcp-request}
 case $dest in a) serial=$a_serial;tcp=$a_tcp;;b) serial=$b_serial;tcp=$b_tcp;;esac
 hex=$(accepted "$key" "$unsigned");rpc "$dest" "$command" "$at" "$serial" "$tcp" "$hex"
 check "$event $token" 'REPLY 0' 'authenticated request'
 reply_hex=$payload
}
response(){
 dest=$1;at=$2;unsigned=$3;key=$4;command=${5-tcp-receive}
 case $dest in a) serial=$a_serial;;b) serial=$b_serial;;esac
 hex=$(accepted "$key" "$unsigned")
 if [ "$command" = tcp-receive ];then
  receive_base=$a_source;receive_peer=$b_source
  [ "$dest" != b ]||{ receive_base=$b_source;receive_peer=$a_source; }
  rpc "$dest" receive "$at" "$receive_peer" "$receive_base" "$hex" 8000000000000000
  check "$event" STATE 'wrong transport produces no success report'
  check "$(awk '{print $NF}' "$root/output")" 0 'same-address UDP reply cannot satisfy TCP transaction'
 fi
 rpc "$dest" "$command" "$at" "$serial" "$hex" 8000000000000000
}
send_check(){
 dest=$1;at=$2;nonce_index=$((nonce_index+1));nonce=$(printf '%024x' "$nonce_index")
 rpc "$dest" send "$at" "$nonce";check "$event" SEND 'check scheduled'
 message=$payload;saved_token=$token
 rpc "$dest" destination "$saved_token";check "$event" TCP-TARGET 'typed TCP destination'
 read -r ignored target_base target_peer target_tcp target_serial <"$root/output"
 case $dest in a) serial=$a_serial;tcp=$a_tcp;;b) serial=$b_serial;tcp=$b_tcp;;esac
 check "$target_tcp" "$tcp" 'destination role'
 case $target_serial in -|"$serial") ;;*) check "$target_serial" "$serial" 'destination owner';;esac
 rpc "$dest" bind "$at" "$saved_token" "$nonce";check "$event" DROP 'TCP bind requires an owned connection'
 rpc "$dest" bind "$at" "$saved_token" "$nonce" 999;check "$event" DROP 'unknown connection cannot bind'
 rpc "$dest" bind "$at" "$saved_token" "$nonce" "$serial";check "$event" BOUND 'socket-bound request'
}
