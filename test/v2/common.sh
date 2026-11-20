v2_work_close() {
    if [ "${KEEP_WORK-no}" = yes ];then printf 'V2 test work: %s\n' "$work"
    else rm -rf "$work";fi
}
