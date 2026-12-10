hexfile(){
 awk -v h="$2" 'BEGIN{for(i=1;i<=length(h);i+=2)printf "%c",(index("0123456789abcdef",substr(h,i,1))-1)*16+index("0123456789abcdef",substr(h,i+1,1))-1}' >"$1"
}
repeat(){ awk -v n="$2" -v h="$3" 'BEGIN{for(i=1;i<=n;i++)printf "%s",h}' >"$1"; }
credentials(){ hexfile "$work/config/username" "$1";hexfile "$work/config/password" "$2"; }
reject_init(){
 serial=$((serial+1))
 if turn_client_init "$work/reject$serial" "$work/server" "$work/config";then
  printf 'FAIL: invalid credential admitted at rejection%s\n' "$serial" >&2;exit 1
 fi
 [ ! -f "$work/reject$serial/key" ]&&[ ! -f "$work/reject$serial/credentials" ]
}
packet(){
 printf '9 00000401\n20 %s\n21 %s\n' "$1" "$2" >"$work/attributes"
 [ "$#" -lt 3 ]||printf '6 %s\n' "$3" >>"$work/attributes"
 turn_awk -v method=3 -v class=3 -v transaction=000102030405060708090a0b -v integrity=no \
  -f "$ICE_ROOT/turn-wire.awk" "$work/attributes" >"$work/packet"
}
fields(){ turn_fields "$work/packet" 3 >"$turn_dir/fields"; }
openssl(){ printf 'called\n' >>"$work/hash-calls";command openssl "$@"; }
