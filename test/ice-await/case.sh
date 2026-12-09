set -eu
cd "$(dirname "$0")/../.."
. test/ice-tcp/agent-helper.sh
peer_shell=${ICE_PEER_SHELL-dash}
. test/ice-await/native.sh
a_password=LLLLLLLLLLLLLLLLLLLLLL;b_password=RRRRRRRRRRRRRRRRRRRRRR
a_role=$AWAIT_ROLE;b_role=controlled;[ "$a_role" != controlled ]||b_role=controlling
rpc a init 0 "$a_role" 9000000000000000 left "$a_password" rght
rpc b init 0 "$b_role" 8000000000000000 rght "$b_password" left
rpc a local 1 1 "$a_source" "$a_source" 2000 localA host
rpc b local 1 1 "$b_source" "$b_source" 2000 localB host
rpc b remote 1 1 "$a_source" "$a_source" 2000 remoteA host
if [ "$AWAIT_CANDIDATES" = wrong-family ];then
 remote=6:00000000000000000000000000000001:4000:0
 [ "$AWAIT_FAMILY" != 6 ]||remote=4:7f000001:4000:0
 rpc a remote 1 1 "$remote" "$remote" 2000 unusable host
fi
rpc a start 100;check "$event" INVALID 'no compatible signaled pair'
rpc a await 100;check "$event" WAITING 'either role awaits an authenticated UDP peer'
rpc b start 100;check "$event" FORMED 'peer knows our address'
# An untrusted MAC never reaches the model and creates no learned candidate.
rpc b send 0 000000000000000000000001;check "$event" SEND 'initial peer check'
initial=$payload;request_token=$token
rpc b bind 0 "$request_token" 000000000000000000000001;check "$event" BOUND 'initial socket binding'
wire b a AAAAAAAAAAAAAAAAAAAAAA "$initial"
if ice_auth "$a_password" <"$work/body" >"$work/rejected";then exit 1;fi
[ ! -s "$work/rejected" ]
rpc a learned;check "$token" 0 'wrong MAC cannot create a prflx candidate'
# A valid MAC on an unowned local endpoint cannot authorize a pair.
wire b a "$a_password" "$initial"
ice_auth "$a_password" <"$work/body" >"$work/authenticated"
hex=$(ice_hex_file "$work/authenticated")
rpc a request 1 "$b_source" "$b_source" "$hex"
check "$event" IGNORE 'unowned source socket rejected'
rpc a learned;check "$token" 0 'unowned socket creates no learned candidate'
rpc a request 1 "$b_source" "$a_source" "$hex"
check "$event $token" 'REPLY 0' 'authenticated check learns peer'
reply=$payload
rpc a learned;check "$token" 1 'one peer-reflexive candidate'
wire a b "$a_password" "$reply"
ice_auth "$a_password" <"$work/body" >"$work/authenticated"
rpc b receive 2 "$a_source" "$b_source" "$(ice_hex_file "$work/authenticated")" 8000000000000000
# Triggered validation runs before either role may treat the learned pair as valid.
rpc a selected 1 1;check "$event" PENDING 'learned pair is not prematurely selected'
. test/ice-await/validate.sh
printf 'PASS: UDP await %s/%s, %s, %s; native MAC/owner rejection, prflx validation and nomination (%s checks)\n' "$peer_shell" "$AWAIT_FAMILY" "$a_role" "$AWAIT_CANDIDATES" "$checks"
