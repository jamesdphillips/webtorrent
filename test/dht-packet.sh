set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C; export LC_ALL
. ./test/dht-helper.sh
# Exact BEP 5 ping example.
printf 'M 0 0 1 4 1000 %s 0 0\n' "$target" > "$node/state"
printf 'd1:ad2:id20:mnopqrstuvwxyz123456e1:q4:ping1:t2:aa1:y1:qe' | packet "$v4"
step
printf 'd1:rd2:id20:abcdefghij0123456789e1:t2:aa1:y1:re' > "$work/want"
cmp "$work/want" "$work/reply"
# Binary tokens and implied source port, separately for both address families.
for ep in "$v4" "$v6"; do
 printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz123456e1:q9:get_peers1:t2:aa1:y1:qe' | packet "$ep"
 step
 cat > "$work/check.awk" <<'AWK'
END {r=b_parse(0);a=b_field[r,"r"];if(b_hex(b_field[a,"token"])!="00ff01")exit 1}
AWK
 od -An -v -tu1 "$work/reply" > "$work/response-bytes"
 awk -f lib/core/bencode.awk -f "$work/check.awk" "$work/response-bytes"
 printf 'd1:ad2:id20:mnopqrstuvwxyz12345612:implied_porti1e9:info_hash20:mnopqrstuvwxyz1234564:porti0e5:token3:\000\377\001e1:q13:announce_peer1:t2:aa1:y1:qe' | packet "$ep"
 step
 cmp "$work/want" "$work/reply"
 printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz123456e1:q9:get_peers1:t2:aa1:y1:qe' | packet "$ep"
 step
 grep '6881 -' "$node/peers-next" >/dev/null
 done
# Previous token is accepted; unknown or absent tokens cannot register peers.
for tok in '\001\000' '\377\377'; do
 printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz1234564:porti5555e5:token2:%be1:q13:announce_peer1:t2:aa1:y1:qe' "$tok" | packet "$v4"
 step
 if [ "$tok" = '\001\000' ]; then cmp "$work/want" "$work/reply"
 else printf 'd1:eli203e5:errore1:t2:aa1:y1:ee' > "$work/error-want"; cmp "$work/error-want" "$work/reply"
 fi
done
# A malformed packet must not replace the last valid routing state.
cp "$node/state" "$work/before"
printf 'd1:a' | packet "$v4"
if step 2> "$work/parse-error"; then exit 1; fi
cmp "$work/before" "$node/state"
# A pending query accepts only the expected source, transaction, and node ID.
printf 'M 0 0 1 1 1000 %s 0 0\nC %s %s 1000 0 0 1 1 - 0\nP x00000002 %s find_node %s 5000 %s\n' "$own" "$v4" "$target" "$v4" "$own" "$target" > "$node/state"
for kind in wrong-source wrong-id wrong-transaction valid; do
 ep=$v4; id=mnopqrstuvwxyz123456; tx='\000\000\000\002'
 case $kind in wrong-source) ep=$v6 ;; wrong-id) id=0123456789abcdefghij ;; wrong-transaction) tx='\000\000\000\003' ;; esac
 printf 'd1:rd2:id20:%s5:nodes0:e1:t4:%b1:y1:r1:v2:LTe' "$id" "$tx" | packet "$ep"
 step
 if [ "$kind" = valid ]; then
  grep "C $v4 $target 1000" "$node/state" >/dev/null
  [ "$(wc -l < "$node/routes-next")" -eq 1 ]
  if grep '^P ' "$node/state" >/dev/null; then exit 1; fi
 else
  grep '^P x00000002 ' "$node/state" >/dev/null
  [ "$(wc -l < "$node/routes-next")" -eq 1 ]
 fi
done
# A timed-out query alone does not mark a previously good node bad.
mode=tick; : > "$work/input"; step
[ "$(wc -l < "$node/send")" -eq 1 ]
now=5000; step
grep "C $v4 $target 1000 0 1 1" "$node/state" >/dev/null
# An unverified cached endpoint may have restarted with a different node ID.
printf 'M 0 0 1 1 1000 %s 0 0\nC %s %s 0 0 0 0 1 - 0\nP x00000002 %s find_node %s 5000 %s\n' "$own" "$v4" "$target" "$v4" "$own" "$target" > "$node/state"
printf 'd1:rd2:id20:0123456789abcdefghij5:nodes0:e1:t4:\000\000\000\0021:y1:re' | packet "$v4"
mode=packet;now=1000;step
grep '^x303132333435363738396162636465666768696a ' "$node/routes-next" >/dev/null
printf 'PASS: DHT ping, binary tokens, IPv4/IPv6 peers, implied ports, source/ID/transaction checks\n'
