stream_write() {
	stream_length=$(wc -c <"$2") || return 1
	[ "$stream_length" -ge 1 ]&&[ "$stream_length" -le 65552 ]||return 1
	frame_chunks "$1/tx" "$2" "$stream_length"
}
