fixture_df_error() {
    printf '9 00000414\n10 0000001a\n' >"$root/response-attributes"
    fixture_response 3 "$1"
}
fixture_df_read() {
    request_df=$(turn_awk -f /dev/stdin "$turn_dir/bytes" <<'AWK'
{for(i=1;i<=NF;i++)b[++n]=$i}
END{if(!turn_layout(b,n,a))exit 1;print (26 in a)+0}
AWK
    ) || return 1
}
fixture_df_allocate() {
    printf '%s %s\n' "$turn_integrity" "$request_df" >>"$root/df-requests"
    if [ "${TURN_DF_TEST-support}" = signed ] || [ -f "$root/reject-df" ];then
        if [ "$request_df" = 1 ];then fixture_df_error sha256;return 0;fi
    fi
    return 1
}
fixture_df_send() {
    printf '%s %s\n' "$request_df" "$(wc -c <"$udp_dir/body")" >>"$root/df-sends"
    [ "$request_df" = 0 ] || udp_df "$root/peer-to" "$root/peer-df" || return 1
    [ "$request_df" = 0 ] || mv "$root/peer-df" "$root/peer-to"
}
