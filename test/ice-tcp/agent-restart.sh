old_a_password=$a_password;old_b_password=$b_password
next_a_password=AAAAAAAAAAAAAAAAAAAAAA;next_b_password=BBBBBBBBBBBBBBBBBBBBBB
rpc a restart 9000 next "$next_a_password" peer;check "$event" RESTARTED 'active ICE restart'
rpc b restart 9000 peer "$next_b_password" next;check "$event" RESTARTED 'passive ICE restart'
rpc a path-valid 9000 "$a_source" "$b_source" "$a_serial";check "$event" VALID 'previous validated path remains receivable during restart'
a_tcp=so;b_tcp=so;a_logical=$a_source;b_logical=$b_source
register a "$a_logical" "$b_source" so so "$a_source"
register b "$b_logical" "$a_source" so so "$b_source"
nonce_index=$((nonce_index+1));nonce=$(printf '%024x' "$nonce_index")
rpc a consent-send 9001 "$nonce" 4000;check "$event $token" 'TCP-CONSENT SEND' 'old path retains consent during restart'
read -r ignored ignored message serial <"$root/output";check "$serial" 8 'retained active socket'
request b 9002 "$message" "$old_b_password" tcp-old-request
response a 9003 "$reply_hex" "$old_b_password" tcp-old-receive
check "$event $token" 'TCP-CONSENT active' 'old credentials refresh old path during restart'
rpc a generation;check "$event $token $payload" 'GENERATION 2 1 1' 'previous path remains live until new validation'
a_password=$next_a_password;b_password=$next_b_password
cycle 9100
start_consent 9203
for side in a b;do
 rpc "$side" generation;check "$event $token $payload" 'GENERATION 2 0 0' 'new consent retires previous generation'
 rpc "$side" selected 1 1;check "$event" TCP-PATH 'retained socket selected after restart'
 read -r ignored serial local_endpoint peer_endpoint tcp <"$root/output"
 expected=8;[ "$side" != b ]||expected=12
 check "$serial" "$expected" 'restart opened no replacement socket'
 check "$tcp" so 'new logical candidate role shares retained socket'
done
hex=$(TCP_PACKET_BYPASS=yes accepted "$old_b_password" "$old_response")
rpc a tcp-old-receive 9204 8 "$hex" 8000000000000000;check "$event" IGNORE 'old generation cannot renew after commitment'
