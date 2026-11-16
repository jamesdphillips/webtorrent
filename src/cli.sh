. "$SRC_DIR/torrent.sh"
mode=download
out=.
out_set=no
stream=no
source=
case ${1-} in
    download|info) mode=$1; shift ;;
esac
while [ "$#" -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --stdout) [ "$out_set" = no ] || fail 'choose --out or --stdout'; stream=yes ;;
        -o|--out)
            [ "$#" -ge 2 ] || fail '--out needs a directory'
            [ "$stream" = no ] || fail 'choose --out or --stdout'
            out=$2
            out_set=yes
            [ -n "$out" ] || fail 'empty output directory'
            shift ;;
        --out=*)
            [ "$stream" = no ] || fail 'choose --out or --stdout'
            out=${1#*=}
            out_set=yes
            [ -n "$out" ] || fail 'empty output directory' ;;
        --) [ -z "$source" ] || fail 'one source required'; shift; [ "$#" -eq 1 ] || fail 'one source required'; source=$1; break ;;
        -*) fail "unknown option: $1" ;;
        *) [ -z "$source" ] || fail 'one source required'; source=$1 ;;
    esac
    shift
done
[ -n "$source" ] || { usage >&2; exit 1; }
[ -n "${WEBTORRENT_ENGINE:-}" ] || fail 'small transport is not yet a download engine; choose a legacy engine explicitly with WEBTORRENT_ENGINE'
engine=$(command -v "$WEBTORRENT_ENGINE") || fail 'WEBTORRENT_ENGINE is not executable'
case $engine in /*) ;; *) engine=$PWD/$engine ;; esac
case $source in
    *[!0123456789abcdefABCDEF]*|'') ;;
    *) [ "${#source}" -ne 40 ] || source="magnet:?xt=urn:btih:$source" ;;
esac
case $source in
    magnet:*|http://*|https://*|/*) ;;
    *) source=$PWD/$source ;;
esac
if [ "$mode" = info ]; then
    [ "$stream" = no ] && [ "$out_set" = no ] || fail 'info takes no output option'
    [ -f "$source" ] || fail 'info needs a local torrent file'
    exec "$engine" metainfo "$source" pprint --files
fi
if [ "$stream" = yes ]; then
    stdout_download
else
    case $out in /*) ;; *) out=./$out ;; esac
    engine "$out" >&2
fi
