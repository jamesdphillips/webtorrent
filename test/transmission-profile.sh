interop_backup() {
    defaults export org.m0k.transmission "$app_root/preferences-before.plist" || return 1
    app_backed=yes
}
interop_close() {
    interop_result=$?
    trap '' INT HUP TERM
    [ -z "$tcp_stopped" ] || kill -CONT $tcp_stopped 2>/dev/null || :
    stop_children "$app_client" "$app_guard" "$app_pid" "$seeder" "$tracker"
    case $app_backed in
        yes)
            if defaults import org.m0k.transmission "$app_root/preferences-before.plist" > "$app_root/restore.log" 2>&1 &&
                defaults export org.m0k.transmission "$app_root/preferences-after.plist" >/dev/null &&
                cmp -s "$app_root/preferences-before.plist" "$app_root/preferences-after.plist";then
                printf 'PASS: original Transmission preferences restored exactly\n'
            else interop_result=1;printf 'FAIL: preference restore; backup kept in %s\n' "$app_root" >&2
            fi ;;
    esac
    if [ "$interop_result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$app_root"
    else printf 'Kept private interoperability work: %s\n' "$app_root"
    fi
    exit "$interop_result"
}
interop_wait() {
    (
        trap - 0
        guard_wait=
        trap 'stop_children "$guard_wait"' 0
        trap 'exit 143' INT HUP TERM
        sleep 120 & guard_wait=$!
        wait "$guard_wait" || exit
        kill -TERM "$app_client" 2>/dev/null || :
    ) & app_guard=$!
    interop_status=0;wait "$app_client" || interop_status=$?;app_client=
    stop_children "$app_guard";app_guard=
    [ "$interop_status" -eq 0 ] || { cat "$app_root/client.log" >&2;return 1; }
}
