work_close() {
    if [ -n "$child" ]; then
        kill "$child" 2>/dev/null || :
        wait "$child" 2>/dev/null || :
    fi
    rm -rf "$work"
}

work_open() {
    work=$(mktemp -d "${TMPDIR:-/tmp}/$1.XXXXXXXX") || exit 1
    child=
    trap 'work_close' 0
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
}

# Link the largest file; no path text is parsed or split.
link_largest() {
    find "$1" -type f -exec sh -c '
        target=$1
        shift
        for file do
            size=$(wc -c < "$file") || exit 1
            old=-1
            if [ -f "$target" ]; then old=$(wc -c < "$target"); fi
            if [ "$size" -gt "$old" ]; then
                ln -f "$file" "$target" || exit 1
            fi
        done
    ' sh "$2" {} +
}
