browser_local_open() {
    own_ufrag=$(openssl rand -hex 4);own_password=$(openssl rand -hex 16);own_tie=$(openssl rand -hex 8)
    ice_gather_plan 1 | awk -v family="${BROWSER_FAMILY:-dual}" '
        {f=index($5,":")?6:4;if((family=="dual"||family==f)&&!seen[f]++)print $5,$1}
    ' > "$root/hosts"
    [ -s "$root/hosts" ]
    id=0
    while read -r host foundation;do
        for copy in 1 2;do
            id=$((id+1))
            "$peer_shell" "$ICE_ROOT/base-worker.sh" "$root/base$id" "$host" "$((65536-id))" "$foundation" "$$" "$udp_binary" > "$root/base$id.log" 2>&1 & child=$!
            jobs="$jobs $child"
            printf '%s %s %s\n' "$id" "$child" "$foundation" >>"$root/base-jobs"
            sleep .02
        done
        if [ -n "${BROWSER_TURN_CONFIG-}" ];then
            id=$((id+1))
            "$peer_shell" "$ICE_ROOT/turn-base-worker.sh" "$root/base$id" "$host" "$((65536-id))" "$foundation" "$$" "$udp_binary" "$BROWSER_TURN_CONFIG" >"$root/base$id.log" 2>&1 &child=$!
            jobs="$jobs $child"
            printf '%s %s %s relay\n' "$id" "$child" "$foundation" >>"$root/base-jobs"
        fi
    done < "$root/hosts"
    gather_deadline=$(($(transport_now "$udp_binary")+50000))
    while read -r id child foundation mode;do
        until [ -f "$root/base$id/ready" ];do
            if ! kill -0 "$child" 2>/dev/null;then
                [ "$mode" = relay ] || return 1
                wait "$child" || :
            elif [ "$(transport_now "$udp_binary")" -ge "$gather_deadline" ];then
                [ "$mode" = relay ] || return 1
                stop_children "$child"
            else sleep .025;continue;fi
                next_jobs=;for job in $jobs;do [ "$job" = "$child" ] || next_jobs="$next_jobs $job";done;jobs=$next_jobs
                printf '%s\n' "$id" >>"$root/turn-unavailable"
            continue 2
        done
        read -r endpoint < "$root/base$id/endpoint" || return 1
        read -r candidate component ignored priority ignored < "$root/base$id/host/candidate" || return 1
        foundation=${candidate#candidate:}
        printf '%s %s %s %s\n' "$id" "$endpoint" "$priority" "$foundation" >> "$root/bases" || return 1
    done <"$root/base-jobs"
}
