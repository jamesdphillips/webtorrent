# Extend the existing traffic fixture's exact-owned cleanup to its extra probe.
early_restart_clean(){
 result=$?;trap '' HUP INT TERM USR2
 udp_close
 stop_children "$restart_probe_job" "$guard" "$left" "$right"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"
 else printf 'Restart early-reply files: %s\n' "$base" >&2;fi
}
trap early_restart_clean 0
