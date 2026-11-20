. "$LIB_DIR/native/datagram.sh"
ice_host_plan() (
	[ "$#" -eq 1 ] || exit 1
	case $1 in [1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-6]) ;; *) exit 1 ;; esac
	LC_ALL=C;export LC_ALL
	awk -v components="$1" -f "$LIB_DIR/ice/address.awk" -f "$LIB_DIR/ice/host-plan.awk" -f "$LIB_DIR/ice/interfaces.awk"
)
ice_gather_plan() (
	. "$LIB_DIR/core/work.sh"
	work_open webtorrent-ice-hosts
	/sbin/ifconfig -a > "$work/interfaces" || exit 1
	ice_host_plan "$@" < "$work/interfaces"
)
ice_host_open() {
	[ "$#" -eq 5 ] && [ -z "${udp_pid-}${udp_reader-}" ] || return 1
	case $3 in [1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-6]) ;; *) return 1 ;; esac
	case $4 in ''|*[!0-9]*|??????*) return 1 ;; esac
	[ "$4" -le 65535 ] || return 1
	case $5 in ''|*[!A-Za-z0-9+/]*) return 1 ;; esac
	[ "${#5}" -le 32 ] || return 1
	printf '%s\n' "$2" | LC_ALL=C awk -f "$LIB_DIR/ice/address.awk" -f "$LIB_DIR/ice/host-check.awk" || return 1
	case $1 in /*) ice_host_dir=$1 ;; *) ice_host_dir=$PWD/$1 ;; esac
	mkdir "$ice_host_dir" || return 1
	udp_binary=${udp_binary:-$ice_host_dir/udp}
	[ -x "$udp_binary" ] || build_datagram "$udp_binary" || return 1
	"$udp_binary" resolve "$2" 0 > "$ice_host_dir/address" || return 1
	if ! udp_open "$ice_host_dir/socket" 0 "$ice_host_dir/address";then udp_close;return 1;fi
	if ! od -An -v -tu1 "$ice_host_dir/address" "$udp_dir/local" |
		LC_ALL=C awk -v foundation="$5" -v component="$3" -v preference="$4" -v endpoint="$ice_host_dir/endpoint" \
		-f "$LIB_DIR/ice/address.awk" -f "$LIB_DIR/ice/host-record.awk" > "$ice_host_dir/candidate";then
		udp_close;return 1
	fi
}
