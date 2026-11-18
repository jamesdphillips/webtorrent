# Storage proof; not yet loaded by the CLI.
resume_open() {
    resume_root=$1/pieces
    [ ! -L "$resume_root" ] && (umask 077; mkdir -p "$resume_root")
}
resume_key() {
    case $1 in ''|*[!0123456789abcdef]*) return 1 ;; esac
    [ "${#1}" -eq 40 ] || return 1
    case $2 in ''|*[!0-9]*) return 1 ;; esac
    [ "$2" -gt 0 ] && [ "$2" -le 4294967295 ]
}
resume_copy() (
    # Validate the private copy, then publish within the destination filesystem.
    [ -f "$1" ] && [ ! -L "$1" ] && [ ! -d "$2" ] || exit 1
    temporary=$(mktemp "$(dirname "$2")/.resume.XXXXXXXX") || exit 1
    trap 'rm -f "$temporary"' 0
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    cp "$1" "$temporary" || exit 1
    [ "$(wc -c < "$temporary")" -eq "$4" ] || exit 1
    digest=$(openssl dgst -sha1 "$temporary") || exit 1
    [ "${digest##* }" = "$3" ] || exit 1
    mv -f "$temporary" "$2"
)
resume_save() {
    resume_key "$2" "$3" && resume_copy "$1" "$resume_root/$2.$3" "$2" "$3"
}
resume_load() {
    resume_key "$1" "$2" && resume_copy "$resume_root/$1.$2" "$3" "$1" "$2"
}
