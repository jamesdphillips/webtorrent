. "$SRC_DIR/torrent.sh"
case ${1-} in
    -h|--help) usage; exit 0 ;;
    info) shift ;;
    '') usage >&2; exit 1 ;;
    *) fail 'torrent downloads are not implemented yet' ;;
esac
case ${1-} in -h|--help) usage; exit 0 ;; --) shift ;; esac
[ "$#" -eq 1 ] || fail 'info needs one local torrent file'
case $1 in /*) source=$1 ;; *) source=$PWD/$1 ;; esac
[ -f "$source" ] && [ -r "$source" ] || fail 'info needs a readable local torrent file'
torrent_info
