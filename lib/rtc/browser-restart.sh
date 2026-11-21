. "$ICE_ROOT/browser-description.sh"
. "$ICE_ROOT/browser-restart-input.sh"
. "$ICE_ROOT/browser-restart-stage.sh"
browser_restart_open() {
    restart_state=idle;restart_previous=no;restart_serial=0;local_sdp_version=1;active_manager=;active_stage=;restart_manager=
    cp "$root/bases" "$root/active-bases" && cp "$remote_sdp" "$root/remote-current.sdp" || return 1
    remote_sdp=$root/remote-current.sdp
}
browser_restart_command() {
    [ -s "$root/restart.request" ] || return 0
    read -r input_serial input_kind input_extra <"$root/restart.request" || return 1
    rm "$root/restart.request" || return 1
    case $input_serial in ''|*[!0-9]*|0|0*|???????????*) return 0;;esac
    [ "$input_serial" -le 2147483647 ] && [ -z "$input_extra" ] || return 0
    if [ "$input_kind" = remote-answer ];then
        [ "$restart_state" = await-answer ] && [ "$input_serial" = "$restart_serial" ] || return 0
        cp "$root/restart.in.sdp" "$restart_stage/remote.sdp" || return 1
        if ! browser_restart_validate answer;then printf '%s invalid-answer\n' "$input_serial" >"$root/restart.rejected";return;fi
        cp "$restart_stage/remote-plan" "$restart_stage/gather/remote-plan.next" && mv "$restart_stage/gather/remote-plan.next" "$restart_stage/gather/remote-plan" || return 1
        restart_state=resolve;return
    fi
    case $restart_state:$input_kind in idle:offer|failed:offer|idle:remote-offer|failed:remote-offer) ;;*) return 0;;esac
    [ "$input_serial" -gt "$restart_serial" ] && [ -f "$root/channel-established" ] || return 0
    prior_restart_stage=${restart_stage-};restart_stage=$root/restart$input_serial
    mkdir "$restart_stage" || return 1
    if [ "$input_kind" = remote-offer ];then
        cp "$root/restart.in.sdp" "$restart_stage/remote.sdp" || return 1
        if ! browser_restart_validate offer;then rm -rf "$restart_stage";restart_stage=$prior_restart_stage;printf '%s invalid-offer\n' "$input_serial" >"$root/restart.rejected";return;fi
    fi
    next_stage=$restart_stage
    if [ "$restart_state" = failed ];then
        restart_stage=$prior_restart_stage;browser_restart_discard || return 1;rm -rf "$restart_stage";restart_stage=$next_stage
    fi
    restart_serial=$input_serial
    browser_restart_snapshot && browser_restart_gather || return 1
    restart_state=gather-offer;[ "$input_kind" != remote-offer ] || restart_state=gather-answer
}
browser_restart_tick() {
    browser_restart_command || return 1
    case $restart_state in idle|failed) return 0;;esac
    if [ "$(transport_now "$udp_binary")" -ge "$restart_limit" ];then browser_restart_fail timeout;return;fi
    case $restart_state in
        gather-offer|gather-answer)
            [ -f "$restart_stage/gather/ready" ] || return 0
            browser_restart_alias || return 1
            if [ "$restart_state" = gather-offer ];then
                browser_restart_describe offer || return 1
                restart_state=await-answer;restart_limit=$(($(transport_now "$udp_binary")+50000))
            else
                cp "$restart_stage/remote-plan" "$restart_stage/gather/remote-plan.next" && mv "$restart_stage/gather/remote-plan.next" "$restart_stage/gather/remote-plan" || return 1
                browser_restart_describe answer || return 1;restart_state=resolve
            fi;;
        resolve) [ ! -f "$restart_stage/gather/remote-ready" ] || browser_restart_apply;;
    esac
}
browser_restart_child_gone() {
    [ "$restart_state" != idle ] || return 1
    for old_job in $old_jobs;do
        if [ "$old_job" = "$1" ];then browser_owned_wait "$1";: >"$root/restart-data-paused";return 0;fi
    done
    if [ "$1" = "$restart_manager" ];then browser_restart_fail worker;return;fi
    return 1
}
