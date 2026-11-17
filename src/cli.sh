. "$SRC_DIR/torrent.sh"
mode=download
out=$PWD
out_set=no
stream=no
source=
case ${1-} in info|download) mode=$1; shift ;; esac
while [ "$#" -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --stdout) [ "$out_set" = no ] || fail 'choose --out or --stdout'; stream=yes ;;
        -o|--out)
            [ "$#" -ge 2 ] || fail '--out needs a directory'
            [ "$stream" = no ] || fail 'choose --out or --stdout'
            out=$2; out_set=yes; shift ;;
        --out=*) [ "$stream" = no ] || fail 'choose --out or --stdout'; out=${1#*=}; out_set=yes ;;
        --) shift; [ "$#" -eq 1 ] && [ -z "$source" ] || fail 'one source required'; source=$1; break ;;
        -*) fail "unknown option: $1" ;;
        *) [ -z "$source" ] || fail 'one source required'; source=$1 ;;
    esac
    shift
done
[ -n "$source" ] || { usage >&2; exit 1; }
[ -n "$out" ] || fail 'empty output directory'
case $out in /*) ;; *) out=$PWD/$out ;; esac
case $source in /*) ;; *) source=$PWD/$source ;; esac
[ -f "$source" ] && [ -r "$source" ] || fail 'needs a readable local torrent file'
if [ "$mode" = info ]; then
    [ "$stream" = no ] && [ "$out_set" = no ] || fail 'info takes no output option'
fi
torrent_run
