work_close() {
    [ -z "${stage-}" ] || rm -rf "$stage"
    rm -rf "$work"
}
work_open() {
    stage=
    work=$(mktemp -d "${TMPDIR:-/tmp}/$1.XXXXXXXX") || exit 1
    trap 'work_close' 0
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
}
