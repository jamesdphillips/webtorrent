# Keep the receive path active while waiting for a real minute-spaced withdrawal.
keep_peer() {
    trap - 0
    sleeper=
    trap 'stop_children "$sleeper"' 0
    trap 'exit 143' INT HUP TERM
    while :;do
        printf '\000\000\000\000' >&3
        sleep 1 & sleeper=$!;wait "$sleeper" || exit;sleeper=
    done
}
keep_peer & ticker=$!
dropped=no
while peer_frame;do
    [ "$type" -eq 20 ] || continue
    [ "$(od -An -j1 -N1 -tu1 "$work/message")" -eq 17 ]
    decode_pex
    [ ! -s "$work/next" ]
    [ "$(($(date +%s)-added_at))" -ge 59 ]
    dropped=yes;break
done
stop_children "$ticker";ticker=
[ "$dropped" = yes ]
