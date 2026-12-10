. "$(dirname "$0")/stun-fixture.sh"
EARLY_ROOT=$PWD/test/stun-wire
. "$EARLY_ROOT/sign.sh"
transaction=b7e7a701bc34d686fa87dfae
for id in 1 2 3;do
 sed -n "${id}p" "$work/vectors"|awk '{for(i=2;i<=NF;i++)printf "%c",$i}' >"$work/golden-$id"
done
key=VOkJxbRl1RmTxUk/WvJxBt
awk -v username=evtj:h6vY -v transaction="$transaction" -v role=controlled -v software=1 -f "$EARLY_ROOT/request.awk" >"$work/unsigned"
early_sign "$work/unsigned" "$key" "$work/signed"
cmp "$work/golden-1" "$work/signed"
early_check_response "$work/golden-2" "$key" "$transaction" >"$work/fields"
grep -qx '4 c0000201 32853' "$work/fields"
early_check_response "$work/golden-3" "$key" "$transaction" >"$work/fields"
grep -qx '6 20010db8123456780011223344556677 32853' "$work/fields"
call(){ "$runner" script/reply-stun "$@" <"$input" >"$work/output"; }
valid(){
 call evtj:h6vY "$test_key" "$test_ip" "$test_port"
 [ "$(wc -c <"$work/output")" -eq 64 ]
 early_check_response "$work/output" "$test_key" "$transaction" >"$work/fields"
 grep -qx "4 $address_hex $test_port" "$work/fields"
}
reject(){
 if call "$@" 2>"$work/error";then exit 1;fi
 [ ! -s "$work/output" ]
}
for runner in dash /bin/sh;do
 for test_key in a "$key" "$(awk 'BEGIN{for(i=0;i<257;i++)printf "A"}')";do
  awk -v username=evtj:h6vY -v transaction="$transaction" -v role=controlled -f "$EARLY_ROOT/request.awk" >"$work/unsigned"
  early_sign "$work/unsigned" "$test_key" "$work/input";input=$work/input
  for tuple in '192.0.2.1 c0000201 32853' '0.0.0.0 00000000 1' '255.255.255.255 ffffffff 65535';do
   read -r test_ip address_hex test_port <<VALUES
$tuple
VALUES
   valid
  done
  reject evtj:other "$test_key" 192.0.2.1 32853
  reject evtj:h6vY wrongpassword 192.0.2.1 32853
  reject evtj:h6vY '' 192.0.2.1 32853
  reject evtj:h6vY "$test_key" 256.0.2.1 32853
  reject evtj:h6vY "$test_key" ::1 32853
  reject evtj:h6vY "$test_key" 192.0.2.1 65536
 done
 od -An -v -tu1 "$work/unsigned"|awk '
 {for(i=1;i<=NF;i++)b[++n]=$i}
 END{
  extra=4096-n-24-8-4;total=n+4+extra
  b[3]=int((total-20+24)/256);b[4]=(total-20+24)%256
  for(i=1;i<=n;i++)printf "%c",b[i]
  printf "%c%c%c%c",128,34,int(extra/256),extra%256
  for(i=0;i<extra;i++)printf "%c",0
 }' >"$work/unsigned-large"
 early_sign "$work/unsigned-large" "$test_key" "$work/large"
 [ "$(wc -c <"$work/large")" -eq 4096 ]
 input=$work/large;test_ip=192.0.2.1;address_hex=c0000201;test_port=32853;valid
 cp "$work/large" "$work/oversized";printf X >>"$work/oversized"
 input=$work/oversized;reject evtj:h6vY "$test_key" 192.0.2.1 32853
 printf 'PASS: %s independent RFC STUN framing, keyed reply, mapped address, short/long keys and4096/4097 bounds\n' "$runner"
done
