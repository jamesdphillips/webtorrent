exchange(){
 source=$1;dest=$2;at=$3
 nonce_index=$((nonce_index+1));nonce=$(printf '%024x' "$((nonce_index+10))")
 rpc "$source" send "$at" "$nonce";check "$event" SEND 'paced triggered check'
 message=$payload;request_token=$token
 rpc "$source" destination "$request_token";check "$event" TARGET 'UDP destination'
 wanted=$b_source;[ "$dest" != a ]||wanted=$a_source
 check "$payload" "$wanted" 'check targets the actual learned endpoint'
 rpc "$source" bind "$at" "$request_token" "$nonce";check "$event" BOUND 'owned UDP check'
 key=$a_password;[ "$dest" != b ]||key=$b_password
 wire "$source" "$dest" "$key" "$message"
 ice_auth "$key" <"$work/body" >"$work/authenticated"
 from=$a_source;to=$b_source
 [ "$source" != b ]||{ from=$b_source;to=$a_source; }
 rpc "$dest" request "$((at+1))" "$from" "$to" "$(ice_hex_file "$work/authenticated")"
 check "$event $token" 'REPLY 0' 'triggered request authenticated'
 reply=$payload
 if [ "${AWAIT_NEGATIVE-no}" = yes ];then
  # RFC 8445 7.2.5.1: a valid MAC does not waive symmetric source checks.
  wire "$source" "$source" "$key" "$reply"
  ice_auth "$key" <"$work/body" >"$work/authenticated"
  rpc "$source" receive "$((at+2))" "$from" "$from" "$(ice_hex_file "$work/authenticated")" 8000000000000000
  check "$event $payload" 'STATE -1' 'wrong native source fails the check'
  rpc "$source" status;check "$token" Failed 'wrong source creates no valid path'
  printf 'PASS: %s IPv%s %s rejects authenticated response from wrong native socket\n' "$peer_shell" "$AWAIT_FAMILY" "$a_role"
  exit 0
 fi
 wire "$dest" "$source" "$key" "$reply"
 ice_auth "$key" <"$work/body" >"$work/authenticated"
 rpc "$source" receive "$((at+2))" "$to" "$from" "$(ice_hex_file "$work/authenticated")" 8000000000000000
 check "$event" STATE 'response delivered'
 check "$(awk '{print $NF}' "$root/output")" 1 'response validated socket-bound transaction'
}
exchange a b 100
if [ "$a_role" = controlling ];then exchange a b 200
else exchange b a 200;fi
for side in a b;do
 rpc "$side" selected 1 1;check "$event" PATH 'both roles select UDP after nomination'
 expected="$a_source $b_source";[ "$side" != b ]||expected="$b_source $a_source"
 check "$token $payload" "$expected" 'selected endpoints match real sockets'
 rpc "$side" status;check "$token" Completed 'ICE completed'
done
