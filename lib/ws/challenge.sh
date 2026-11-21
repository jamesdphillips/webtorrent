# Caller owns a private directory. Check each crypto step, not a pipeline tail.
wsh_accept() {
    printf '%s258EAFA5-E914-47DA-95CA-C5AB0DC85B11' "$2" > "$1/challenge" || return 1
    /usr/bin/openssl dgst -sha1 -binary < "$1/challenge" > "$1/digest" || return 1
    /usr/bin/openssl base64 -A < "$1/digest"
}
wsh_challenge() {
    /usr/bin/openssl rand 16 > "$1/nonce" || return 1
    wsh_key=$(/usr/bin/openssl base64 -A < "$1/nonce") || return 1
    wsh_expected=$(wsh_accept "$1" "$wsh_key") || return 1
}
