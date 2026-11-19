# HTTP bytes are provisional until the torrent's piece checks succeed.
resume_http_open() {
	http_root=$state/http
	[ ! -L "$http_root" ] || return 1
	http_key=$({ cat "$work/info"; printf '%s' "$seed"; } | openssl dgst -sha256) || return 1
	http_directory=$http_root/${http_key##* }
	[ ! -L "$http_directory" ] || return 1
	(umask 077; mkdir -p "$http_directory") || return 1
	http_reused=no; http_retry=no
}
resume_http_close() {
	[ -n "${http_pending-}" ] || return 0
	if [ -f "$http_pending" ] && [ ! -d "$http_saved" ] && [ "$(wc -c < "$http_pending")" -le "$http_size" ]; then
		mv -f "$http_pending" "$http_saved" || return 1
	else rm -f "$http_pending"
	fi
	http_pending=
}
resume_http_fetch() {
	http_size=$2
	http_saved=$http_directory/$index.part
	http_pending=$(mktemp "$http_directory/.incoming.XXXXXXXX") || return 1
	if [ -f "$http_saved" ] && [ ! -L "$http_saved" ] && [ "$(wc -c < "$http_saved")" -le "$2" ]; then
		cp "$http_saved" "$http_pending" || return 1
	fi
	http_offset=$(wc -c < "$http_pending")
	[ "$http_offset" -eq 0 ] || http_reused=yes
	http_status=0
	if [ "$http_offset" -lt "$2" ]; then
		fetch_file "$1" "$2" "$http_pending" 0 "$http_offset" || http_status=$?
		case $http_status in
			33|36) : > "$http_pending"; http_status=0
				fetch_file "$1" "$2" "$http_pending" || http_status=$? ;;
		esac
	fi
	resume_http_close || return 1
	[ "$http_status" -eq 0 ] && cp "$http_saved" "$3"
}
