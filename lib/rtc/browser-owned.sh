browser_owned_wait() {
    owned=no
    for job in $jobs;do [ "$job" != "$1" ] || owned=yes;done
    [ "$owned" = yes ] || return 0
    wait "$1" || :
    next_jobs=;for job in $jobs;do [ "$job" = "$1" ] || next_jobs="$next_jobs $job";done;jobs=$next_jobs
}
