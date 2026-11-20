interop_backup() {
    defaults export org.m0k.transmission "$app_root/preferences-before.plist" || return 1
    app_backed=yes
}
interop_restore() {
    [ "$#" -eq 3 ] && plutil -lint "$2" >/dev/null && defaults delete "$1" &&
        defaults import "$1" "$2" && defaults export "$1" - > "$3" &&
        plutil -convert xml1 -o "$3.before" "$2" && cmp -s "$3.before" "$3"
}
interop_stop_profiles() {
    for profile in seed-profile download-profile;do
        [ -f "$app_root/$profile/lock" ] || continue
        for owner in $(/usr/sbin/lsof -t "$app_root/$profile/lock" 2>/dev/null || :);do
            [ "$(ps -p "$owner" -o comm=)" = "$app_binary" ] || continue
            kill -TERM "$owner" 2>/dev/null || continue
            tries=0
            while kill -0 "$owner" 2>/dev/null;do
                tries=$((tries+1));[ "$tries" -lt 100 ] || return 1;sleep .1
            done
        done
    done
}
interop_close() {
    interop_result=$?
    trap '' INT HUP TERM
    [ -z "$tcp_stopped" ] || kill -CONT $tcp_stopped 2>/dev/null || :
    stop_children "$app_client" "$app_guard" "$app_pid" "$seeder" "$tracker"
    if ! interop_stop_profiles;then
        printf 'FAIL: private app profile is still in use; backup kept in %s\n' "$app_root" >&2
        exit 1
    fi
    case $app_backed in
        yes)
            if interop_restore org.m0k.transmission "$app_root/preferences-before.plist" "$app_root/preferences-after.plist" > "$app_root/restore.log" 2>&1;then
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
        guard_ticks=0
        while [ "$guard_ticks" -lt 120 ] && kill -0 "$app_pid" 2>/dev/null;do
            sleep 1 & guard_wait=$!
            wait "$guard_wait" || exit
            guard_wait=;guard_ticks=$((guard_ticks+1))
        done
        kill -TERM "$app_client" 2>/dev/null || :
    ) & app_guard=$!
    interop_status=0;wait "$app_client" || interop_status=$?;app_client=
    stop_children "$app_guard";app_guard=
    [ "$interop_status" -eq 0 ] || { cat "$app_root/client.log" >&2;return 1; }
}
