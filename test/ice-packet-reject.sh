. "$(dirname "$0")/stun-fixture.sh"
. ./test/ice-packet/helpers.sh
password=VOkJxbRl1RmTxUk/WvJxBt
sed -n '1p' "$work/vectors" | awk '{for(i=2;i<=NF;i++)printf "%c",$i}' > "$work/original"
od -An -v -tu1 "$work/original" > "$work/original.bytes"
for mode in badmac badfingerprint sha256;do
    ice_awk -v mode="$mode" -f test/ice-packet/mutate.awk "$work/original.bytes" > "$work/mutated"
    if ice_auth "$password" < "$work/mutated" > "$work/rejected";then printf 'FAIL: accepted %s\n' "$mode" >&2;exit 1;fi
    [ ! -s "$work/rejected" ]
done
for mode in priority missing-role both-roles nominate unknown;do
    ice_awk -v mode="$mode" -f test/ice-packet/mutate.awk "$work/original.bytes" > "$work/unsigned"
    ice_seal "$password" < "$work/unsigned" > "$work/mutated"
    ice_auth "$password" < "$work/mutated" > "$work/accepted"
    if ice_inspect "$work/accepted" -v kind=request -v local_ufrag=evtj -v remote_ufrag=h6vY > "$work/rejected" 2> "$work/reject.error";then printf 'FAIL: accepted ICE fields %s\n' "$mode" >&2;exit 1;fi
    [ ! -s "$work/rejected" ]
    expected=400;[ "$mode" != unknown ] || expected=420
    grep "request error $expected" "$work/reject.error" >/dev/null
done
ice_awk -v mode=after-role -f test/ice-packet/mutate.awk "$work/original.bytes" > "$work/mutated"
ice_auth "$password" < "$work/mutated" > "$work/accepted"
ice_inspect "$work/accepted" -v kind=request -v local_ufrag=evtj -v remote_ufrag=h6vY > "$work/fields"
grep '^controlled 932ff9b151263b36 ' "$work/fields" >/dev/null
dd if=/dev/zero of="$work/oversized" bs=65553 count=1 2>/dev/null
if ice_auth "$password" < "$work/oversized" > "$work/rejected";then exit 1;fi
[ ! -s "$work/rejected" ]
sed -n '2p' "$work/vectors" | awk '{for(i=2;i<=NF;i++)printf "%c",$i}' > "$work/response"
od -An -v -tu1 "$work/response" > "$work/response.bytes"
ice_awk -v mode=unknown -f test/ice-packet/mutate.awk "$work/response.bytes" > "$work/unsigned"
ice_seal "$password" < "$work/unsigned" > "$work/response"
ice_auth "$password" < "$work/response" > "$work/accepted"
if ice_inspect "$work/accepted" -v transaction=b7e7a701bc34d686fa87dfae > "$work/rejected";then
    printf 'FAIL: accepted response with unknown required attribute\n' >&2;exit 1
fi
[ ! -s "$work/rejected" ]
printf 'PASS: wrong MAC with fresh CRC, bad fingerprint, unsupported-algorithm downgrade, authenticated bad ICE fields, post-integrity role injection and bounded input rejection\n'
