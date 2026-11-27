# Native monotonic milliseconds.
transport_now() {
 clock_words=$("$1"|od -Ad -v -tu8)||return 1
 set -- $clock_words
 [ "$#" -eq 3 ]&&[ "$1" -eq 0 ]&&[ "$3" -eq 8 ]&&[ "$2" -gt 0 ]||return 1
 printf '%s\n' "$(($2/1000000))"
}
