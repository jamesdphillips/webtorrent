. "$PROJECT_TEST_ROOT/rtc-traffic/io.sh"
identity_signal(){
 printf '%s %s %s\n' "$2" "$3" "${4-}" >"$1/restart.next"&&mv "$1/restart.next" "$1/restart.request"
}
