fetch_file() {
    curl --disable --fail --location --silent --show-error --globoff \
        --proto '=http,https' --proto-redir '=http,https' --max-redirs 5 \
        --connect-timeout 15 --speed-time 30 --speed-limit 1 \
        --max-time "${4-0}" \
        --max-filesize "$2" --output "$3" -- "$1" & fetch_child=$!
    fetch_status=0
    wait "$fetch_child" || fetch_status=$?
    fetch_child=
    return "$fetch_status"
}
