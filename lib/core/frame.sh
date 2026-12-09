# One framed datagram per private directory; 1 means EOF, 2 means bad framing.
frame_read() {
	dd bs=1 count=4 >"$1/header" 2>/dev/null||return 2
	frame_count=$(wc -c <"$1/header")
	[ "$frame_count" -ne 0 ]||return 1
	[ "$frame_count" -eq 4 ]||return 2
	set -- "$1" $(od -An -v -tu1 "$1/header")
	frame_size=$(($2 + 256 * $3 + 65536 * $4 + 16777216 * $5))
	[ "$frame_size" -ge 1 ]&&[ "$frame_size" -le 4096 ]||return 2
	dd bs=1 count="$frame_size" >"$1/payload" 2>/dev/null||return 2
	[ "$(wc -c <"$1/payload")" -eq "$frame_size" ]||return 2
}
frame_wrap() {
	frame_size=$(wc -c <"$1/payload")
	[ "$frame_size" -ge 1 ]&&[ "$frame_size" -le 4096 ]||return 2
	awk -v n="$frame_size" 'BEGIN {
		for (i=0; i<4; i++) { printf "%c",n%256; n=int(n/256) }
	}' >"$1/header"
}
# Split a caller-checked byte count into native frames, written to descriptor 7.
frame_chunks() {
	frame_block=0
	while [ "$frame_block" -lt "$((($3+4095)/4096))" ];do
		dd if="$2" of="$1/payload" bs=4096 skip="$frame_block" count=1 2>/dev/null||return 1
		frame_wrap "$1"&&cat "$1/header" "$1/payload" >&7||return 1
		frame_block=$((frame_block+1))
	done
}
# Writers sharing a FIFO must use the same lock for a complete header and body.
frame_send() (
	frame_locked=no
	trap '[ "$frame_locked" = no ] || rmdir "$3"' 0
	trap 'exit 130' INT
	trap 'exit 143' TERM HUP
	frame_tries=0
	until mkdir "$3" 2>/dev/null; do
		frame_tries=$((frame_tries + 1))
		[ "$frame_tries" -lt 10 ]||exit 2
		sleep 1
	done
	frame_locked=yes
	cat "$1/header" "$1/payload" >"$2"
)
