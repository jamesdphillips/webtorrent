udp_route() ( udp_route_exec "$@"; )
udp_route_exec() {
	set -eu
	case ${1-}:$# in
		in:8|out:3) ;;
		*) exit 1 ;;
	esac
	LC_ALL=C
	export LC_ALL
	. "$LIB_DIR/core/frame.sh"
	. "$LIB_DIR/ice/reply.sh"
	route_work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-route.XXXXXXXX") || exit 1
	trap 'rm -rf "$route_work"' 0
	trap 'exit 130' INT
	trap 'exit 143' TERM HUP
	while :; do
		status=0
		frame_read "$route_work" || status=$?
		case $status in 0) ;; 1) exit 0 ;; *) exit 2 ;; esac
		first=$(od -An -N1 -tu1 "$route_work/payload") || exit 1
		if [ "$first" -ge 20 ] && [ "$first" -le 63 ]; then
			if [ "$1" = in ]; then
				cat "$route_work/header" "$route_work/payload" >"$4" || exit 1
			else
				frame_send "$route_work" "$2" "$3" || exit 1
			fi
		elif [ "$first" -le 3 ] && [ "$1" = in ]; then
			if stun_reply "$5" "$6" "$7" "$8" \
				<"$route_work/payload" >"$route_work/reply"; then
				mv "$route_work/reply" "$route_work/payload" || exit 1
				frame_wrap "$route_work" || exit 1
				frame_send "$route_work" "$2" "$3" || exit 1
			fi
		fi
	done
}
