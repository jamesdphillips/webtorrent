fixture_redirect() {
    read -r alternate <"$root/alternate" || return 1
    printf '9 00000300\n' >"$root/response-attributes" || return 1
    turn_awk -v endpoint="$alternate" -f /dev/stdin >>"$root/response-attributes" <<'AWK' || return 1
BEGIN{
    if(!ice_endpoint_valid(endpoint))exit 1
    split(endpoint,e,":");printf "32803 00%02x%04x%s\n",(e[1]==4?1:2),e[3],e[2]
}
AWK
    if [ -f "$root/alternate-domain" ];then printf '32771 %s\n' "$(turn_hex "$root/alternate-domain")" >>"$root/response-attributes" || return 1;fi
    fixture_response 3 sha256 || return 1
    : >"$root/redirected"
}
