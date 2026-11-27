. "$LIB_DIR/ice/check.sh"
. "$ICE_ROOT/turn-crypto.sh"
turn_awk() { ice_check_awk -f "$ICE_ROOT/turn-layout.awk" -f "$ICE_ROOT/turn-address.awk" -f "$ICE_ROOT/turn-security.awk" -f "$ICE_ROOT/turn-redirect.awk" "$@"; }
turn_hex() { od -An -v -tx1 "$1" | tr -d ' \n'; }
turn_unhex() {
    awk '{for(i=1;i<=length($0);i+=2)printf "%c",(index("0123456789abcdef",substr($0,i,1))-1)*16+index("0123456789abcdef",substr($0,i+1,1))-1}'
}
turn_xor_attribute() {
    turn_awk -v endpoint="$1" -v transaction="$2" -v type="$3" -f /dev/stdin <<'AWK'
BEGIN{hex=turn_xor_encode(endpoint,transaction);if(hex=="")exit 1;print type,hex}
AWK
}
turn_fields() {
    od -An -v -tu1 "$1" >"$turn_dir/bytes" || return 1
    turn_awk -v method="${2-}" -v transaction="${3-}" -f "$ICE_ROOT/turn-fields.awk" "$turn_dir/bytes"
}
turn_load_fields() {
    turn_unknown_df=0 turn_status= turn_integrity=no turn_lifetime= turn_relay= turn_mapped= turn_peer= turn_data= turn_class= turn_have_data=no turn_alternate= turn_alt_domain=
    while read -r field value;do
        case $field in
            UNKNOWNDF) turn_unknown_df=$value;;
            ALTERNATE) turn_alternate=$value;;DOMAIN) turn_alt_domain=$value;;
            STATUS) turn_status=$value;;INTEGRITY) turn_integrity=$value;;CLASS) turn_class=$value;;
            LIFETIME) turn_lifetime=$value;;RELAY) turn_relay=$value;;MAPPED) turn_mapped=$value;;
            PEER) turn_peer=$value;;DATA) turn_data=$value;turn_have_data=yes;;
        esac
    done <"$1"
}
