. "$(dirname "$0")/stun-fixture.sh"
. ./test/ice-packet/helpers.sh
password=VOkJxbRl1RmTxUk/WvJxBt
transaction=b7e7a701bc34d686fa87dfae
for vector in 1 2 3;do
    sed -n "${vector}p" "$work/vectors" | awk '{for(i=2;i<=NF;i++)printf "%c",$i}' > "$work/golden-$vector"
    ice_auth "$password" < "$work/golden-$vector" > "$work/accepted"
    cmp "$work/golden-$vector" "$work/accepted"
done
ice_inspect "$work/golden-1" -v kind=request -v local_ufrag=evtj -v remote_ufrag=h6vY > "$work/fields"
grep '^controlled 932ff9b151263b36 1845494271 0 b7e7a701bc34d686fa87dfae h6vY$' "$work/fields" >/dev/null
ice_inspect "$work/golden-2" -v transaction="$transaction" > "$work/fields"
grep '^0 4 c0000201 32853$' "$work/fields" >/dev/null
ice_inspect "$work/golden-3" -v transaction="$transaction" > "$work/fields"
grep '^0 6 20010db8123456780011223344556677 32853$' "$work/fields" >/dev/null
if ice_auth AAAAAAAAAAAAAAAAAAAAAA < "$work/golden-1" > "$work/rejected";then exit 1;fi
[ ! -s "$work/rejected" ]
for role in controlling controlled;do
    nominate=0;[ "$role" != controlling ] || nominate=1
    ice_awk -v kind=request -v transaction="$transaction" -v username=evtj:h6vY -v role="$role" -v tie=fffffffffffffffe -v priority=1845494271 -v nominate="$nominate" -f test/ice-packet/emit.awk > "$work/unsigned"
    ice_seal "$password" < "$work/unsigned" > "$work/request"
    ice_auth "$password" < "$work/request" > "$work/accepted"
    cmp "$work/request" "$work/accepted"
    ice_inspect "$work/accepted" -v kind=request -v local_ufrag=evtj -v remote_ufrag=h6vY > "$work/fields"
    grep "^$role fffffffffffffffe 1845494271 $nominate $transaction h6vY$" "$work/fields" >/dev/null
    for address in c0000201 20010db8123456780011223344556677;do
        ice_reply_packet "$work/request" -v code=0 -v address="$address" -v port=32853 > "$work/response"
        ice_auth "$password" < "$work/response" > "$work/accepted"
        ice_inspect "$work/accepted" -v transaction="$transaction" > "$work/fields"
        grep "^0 [46] $address 32853$" "$work/fields" >/dev/null
    done
    ice_reply_packet "$work/request" -v code=487 > "$work/error-response"
    ice_auth "$password" < "$work/error-response" > "$work/accepted"
    ice_inspect "$work/accepted" -v transaction="$transaction" > "$work/fields"
    grep '^487 ' "$work/fields" >/dev/null
done
if ice_inspect "$work/golden-1" -v kind=request -v local_ufrag=other -v remote_ufrag=h6vY > "$work/rejected" 2> "$work/reject.error";then exit 1;fi
[ ! -s "$work/rejected" ]
if ice_inspect "$work/golden-2" -v transaction=000000000000000000000000 > "$work/rejected";then exit 1;fi
[ ! -s "$work/rejected" ]
printf 'PASS: published STUN request/IPv4/IPv6 authentication, exact role fields, request signing, mapped responses, correlated role errors and bad credentials\n'
