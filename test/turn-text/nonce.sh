# Quoted-text NONCE grammar is separate from OpaqueString credentials.
credentials 75c3a9 70c3b1
turn_client_init "$work/nonce" "$work/server" "$work/config"
realm=7265616c6d2dc3a9
nonce_valid(){
 packet "$realm" "$1";fields
 grep "^NONCE $1$" "$turn_dir/fields" >/dev/null
 turn_apply_challenge
 grep "^21 $1$" "$turn_dir/credentials" >/dev/null
 [ "$turn_nonce" = "$1" ]
 cmp "$work/key-expected" "$turn_dir/key"
}
for value in 6e 63c3a9 c285 09 200920 0d0a20 200d0a09 6e0d0a200d0a0965 5c22 5c5c 5c5c5c22 5c7f0d0a20 5c00 5c09 5c0b 5c0c 5c0e 5c7f;do
 nonce_valid "$value"
done
# Raw scalar counts include both bytes of ASCII quoted pairs and all LWS bytes.
repeat "$work/nonce-hex" 127 6e;nonce_valid "$(cat "$work/nonce-hex")"
repeat "$work/nonce-hex" 127 f09f9982;nonce_valid "$(cat "$work/nonce-hex")"
repeat "$work/nonce-hex" 63 5c00
nonce_valid "$(cat "$work/nonce-hex")6e"
cp "$turn_dir/key" "$work/nonce-key-before"
cp "$turn_dir/credentials" "$work/nonce-credentials-before"
: >"$work/hash-calls"
nonce_invalid(){
 packet "$realm" "$1"
 if fields;then printf 'FAIL: invalid NONCE accepted\n' >&2;exit 1;fi
 [ ! -s "$turn_dir/fields" ]&&[ ! -s "$work/hash-calls" ]
 cmp "$work/nonce-key-before" "$turn_dir/key"
 cmp "$work/nonce-credentials-before" "$turn_dir/credentials"
}
for value in '' 00 01 08 0a 0b 0c 0d 0e 1f 7f 22 6122 5c5c22 5c0d0a20 5c 5c0a 5c0d 5cc3a9 5c80 0d20 0d0a 0d0a41 0a20 0d0d0a20 80 c0af eda080 f4908080 e282;do
 nonce_invalid "$value"
done
for pair in 128:6e 128:f09f9982 64:5c00;do
 repeat "$work/nonce-hex" "${pair%:*}" "${pair#*:}"
 nonce_invalid "$(cat "$work/nonce-hex")"
done
# Padding cannot supply the required WSP after a terminal CRLF.
printf '9 00000401\n20 %s\n21 0d0a\n' "$realm" >"$work/attributes"
turn_awk -v method=3 -v class=3 -v transaction=000102030405060708090a0b -v integrity=no -v fingerprint=no \
 -f "$ICE_ROOT/turn-wire.awk" "$work/attributes" >"$work/packet-zero-padding"
od -An -v -tu1 "$work/packet-zero-padding"|awk '
 {for(i=1;i<=NF;i++)b[++n]=$i}
 END{b[n-1]=b[n]=32;for(i=1;i<=n;i++)printf "%c",b[i]}' >"$work/packet"
if fields;then exit 1;fi
[ ! -s "$turn_dir/fields" ]&&[ ! -s "$work/hash-calls" ]
cmp "$work/nonce-credentials-before" "$turn_dir/credentials"
printf 'PASS: NONCE quoted pairs/LWS preserve exact bytes; malformed UTF8/grammar and128-scalar values reject before key work\n'
