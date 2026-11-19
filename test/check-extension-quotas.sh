# Each independently loaded extension owns extensions/NAME/.
check_extensions() {
    extension_source=0; extension_interfaces=0
    for directory in extensions/*; do
        [ -d "$directory" ] || continue
        set -- $(sizes "$directory" '' source)
        extension_source=$((extension_source+$1))
        limit "$directory source" "$1" "$extension_total_max"
        limit "$directory source file" "$2" "$source_file_max"
        set -- $(sizes "$directory" '' interface)
        extension_interfaces=$((extension_interfaces+$1))
        limit "$directory interfaces" "$1" "$extension_total_max"
        limit "$directory interface file" "$2" "$source_file_max"
    done
    set -- $(sizes extensions '' source); all_source=$1
    set -- $(sizes extensions '' interface)
    if [ "$all_source" -ne "$extension_source" ] || [ "$1" -ne "$extension_interfaces" ]; then
        printf 'FAIL: extension files must belong to extensions/NAME/\n'; failed=1
    fi
}
