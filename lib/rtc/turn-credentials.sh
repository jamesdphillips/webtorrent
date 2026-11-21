turn_apply_challenge() {
    turn_awk -f "$ICE_ROOT/turn-challenge.awk" "$turn_dir/fields" >"$turn_dir/challenge" || return 1
    next_selection= next_anonymous=0 next_algorithms= next_realm= next_nonce=
    while read -r field value;do
        case $field in
            SELECTION) next_selection=$value;;ANONYMOUS) next_anonymous=$value;;
            ALGORITHMS) next_algorithms=$value;;REALM) next_realm=$value;;NONCE) next_nonce=$value;;
        esac
    done <"$turn_dir/challenge"
    [ "${turn_selection-}" != 2 ] || [ "$next_selection" = 2 ] || return 1
    [ "${turn_anonymous-0}" != 1 ] || [ "$next_anonymous" = 1 ] || return 1
    [ -z "${turn_realm-}" ] || [ "$turn_realm" = "$next_realm" ] || return 1
    [ "${turn_nonce-}" != "$next_nonce" ] || return 1
    turn_realm=$next_realm;turn_nonce=$next_nonce;turn_selection=$next_selection;turn_anonymous=$next_anonymous
    cat "$turn_credentials/username" >"$turn_dir/user-realm" && printf ':' >>"$turn_dir/user-realm" || return 1
    printf '%s\n' "$turn_realm" | turn_unhex >>"$turn_dir/user-realm" || return 1
    cat "$turn_dir/user-realm" >"$turn_dir/key-input" && printf ':' >>"$turn_dir/key-input" && \
        cat "$turn_credentials/password" >>"$turn_dir/key-input" || return 1
    hash=md5;[ "$turn_selection" != 2 ] || hash=sha256
    if ! openssl dgst "-$hash" -binary "$turn_dir/key-input" >"$turn_dir/key";then rm -f "$turn_dir/key-input";return 1;fi
    rm -f "$turn_dir/key-input"
    turn_keyhex=$(turn_hex "$turn_dir/key") || return 1
    turn_mac=sha256;turn_integrity_mode=sha256
    if [ "$turn_selection" = legacy ];then turn_mac=sha1;turn_integrity_mode=yes;fi
    turn_user=$(turn_hex "$turn_credentials/username") || return 1
    turn_username_type=6
    if [ "$turn_anonymous" = 1 ];then
        openssl dgst -sha256 -binary "$turn_dir/user-realm" >"$turn_dir/userhash" || return 1
        turn_user=$(turn_hex "$turn_dir/userhash") || return 1;turn_username_type=30
    fi
    {
        printf '%s %s\n20 %s\n21 %s\n' "$turn_username_type" "$turn_user" "$turn_realm" "$turn_nonce"
        if [ "$turn_selection" != legacy ];then
            printf '32770 %s\n29 000%s0000\n' "$next_algorithms" "$turn_selection"
        fi
    } >"$turn_dir/credentials"
}
