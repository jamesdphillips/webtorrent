stream_application() {
    app_io=
    trap 'stop_children "$app_io"' 0
    trap 'exit 143' INT HUP TERM
    exec 9> "$root/app-in"
    cat "$root/app-out" > "$root/server-out" & app_io=$!
    wait "$app_io";app_io=
    cmp "$work/client-in" "$root/server-out"
    cat "$work/server-in" >&9 & app_io=$!
    wait "$app_io";app_io=
    exec 9>&-
}
