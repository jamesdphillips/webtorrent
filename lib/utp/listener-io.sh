utp_pool_actors() (
    set -eu
    pool_app=;pool_reader=;pool_writer=;pool_guard=
    trap 'stop_children "$pool_guard" "$pool_app" "$pool_reader" "$pool_writer"' 0
    trap 'exit 143' INT HUP TERM
    exec 7>&- 8<&-
    mkfifo "$utp_root/input-credit" "$utp_root/output-ready" "$utp_root/app-in" "$utp_root/app-out"
    exec 3<>"$utp_root/app-in" 4<>"$utp_root/app-out"
    exec 5<>"$utp_root/input-credit" 9<>"$utp_root/output-ready" 6<"$utp_root/app-out"
    (exec < "$utp_root/app-in" > "$utp_root/app-out" 3>&- 4>&- 5>&- 6<&- 9>&-;utp_pool_application) & pool_app=$!
    (exec 3>&- 4>&- 7>&- 8<&- 9>&-;utp_input) & pool_reader=$!
    (exec > "$utp_root/app-in" 3>&- 4>&- 5>&- 6<&- 7>&- 8<&-;utp_output) & pool_writer=$!
    exec 3>&- 4>&- 5>&- 6<&- 9>&-
    printf '%s\n' "$pool_app" "$pool_reader" "$pool_writer" > "$utp_root/actors"
    watch_parent "$$" "$pool_app" "$pool_reader" "$pool_writer" & pool_guard=$!
    printf '%s\n' "$pool_guard" >> "$utp_root/actors"
    : > "$utp_root/actors-ready"
    wait "$pool_guard"
)
utp_pool_remove() {
    if [ -f "$utp_root/controller" ];then stop_children "$(cat "$utp_root/controller")";fi
    exec 5>&- 9>&-
    rm -rf "$utp_root"
}
utp_pool_tick() {
    kill -0 "$(cat "$utp_root/controller")" 2>/dev/null || return 1
    utp_now=$(transport_now "$udp_binary") || return 1
    IFS= read -r pool_started < "$utp_root/started"
    IFS=' ' read -r utp_phase utp_pending utp_fin utp_eof utp_ready utp_activity utp_rto < "$utp_root/status"
    [ "$((utp_now-utp_activity))" -lt 120000 ] || return 1
    if [ "$utp_phase" = syn-recv ];then [ "$((utp_now-pool_started))" -lt 30000 ] || return 1;fi
    [ -f "$utp_root/actors-ready" ] || return 0
    read -r pool_app pool_reader pool_writer pool_guard <<EOF
$(tr '\n' ' ' < "$utp_root/actors")
EOF
    kill -0 "$pool_guard" 2>/dev/null || return 1
    kill -0 "$pool_reader" 2>/dev/null || [ -f "$utp_root/input-eof" ] || return 1
    kill -0 "$pool_writer" 2>/dev/null || [ -f "$utp_root/output-done" ] || return 1
    cp "$utp_root/to" "$udp_dir/to" || return 1
    exec 5<>"$utp_root/input-credit" 9<>"$utp_root/output-ready"
    utp_stage || return 1
    if [ "$utp_eof" -eq 1 ] && [ "$utp_ready" -eq 0 ] && [ ! -f "$utp_root/delivery" ];then
        if [ ! -f "$utp_root/remote-eof" ];then : > "$utp_root/remote-eof";printf '\n' >&9;fi
        if [ "$utp_fin" -eq 1 ] && [ "$utp_pending" -eq 0 ];then
            if [ ! -f "$utp_root/linger" ];then printf '%s\n' "$((utp_now+2*utp_rto+1000))" > "$utp_root/linger";fi
            IFS= read -r pool_linger < "$utp_root/linger"
            [ "$utp_now" -lt "$pool_linger" ] || return 1
        fi
    fi
    exec 5>&- 9>&-
    [ "$((utp_now-utp_activity))" -lt 120000 ]
}
