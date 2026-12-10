credentials 75c3a9 70c3b1
turn_client_init "$work/auth" "$work/server" "$work/config"
realm=7265616c6d2dc3a9
packet "$realm" 6e31;fields
turn_apply_challenge
hexfile "$work/key-expected-input" 75c3a93a7265616c6d2dc3a93a70c3b1
command openssl dgst -md5 -binary "$work/key-expected-input" >"$work/key-expected"
cmp "$work/key-expected" "$turn_dir/key"
grep '^6 75c3a9$' "$turn_dir/credentials" >/dev/null
grep '^20 7265616c6d2dc3a9$' "$turn_dir/credentials" >/dev/null
# Later challenges use the admitted copy, even if source files change.
credentials 80 0a
packet "$realm" 6e32;fields;turn_apply_challenge
cmp "$work/key-expected" "$turn_dir/key"
cp "$turn_dir/key" "$work/key-before";cp "$turn_dir/credentials" "$work/credentials-before"
: >"$work/hash-calls"
for bad in 80 0a c285;do
 packet "$bad" 6e33
 if fields;then turn_apply_challenge;exit 1;fi
 [ ! -s "$turn_dir/fields" ]&&[ ! -s "$work/hash-calls" ]
 cmp "$work/key-before" "$turn_dir/key";cmp "$work/credentials-before" "$turn_dir/credentials"
done
# A different otherwise valid realm is rejected before key derivation/reflection.
packet 6f74686572 6e34;fields
if turn_apply_challenge;then exit 1;fi
[ ! -s "$work/hash-calls" ]
cmp "$work/key-before" "$turn_dir/key";cmp "$work/credentials-before" "$turn_dir/credentials"
# Anonymous username negotiation retains exact USERHASH input bytes.
packet "$realm" 6f624d61744a6f7332514141416e35;fields;turn_apply_challenge
hexfile "$work/userhash-input" 75c3a93a7265616c6d2dc3a9
expected=$(command openssl dgst -sha256 "$work/userhash-input");expected=${expected##* }
grep "^30 $expected$" "$turn_dir/credentials" >/dev/null
cmp "$work/key-expected" "$turn_dir/key"
