verb=download
case ${1-} in
    ''|*[!a-z-]*) ;;
    *) binding=$SRC_DIR/../script/$1-webtorrent
       if [ -f "$binding" ] && [ -x "$binding" ];then verb=$1;shift;fi ;;
esac
. "$SRC_DIR/../script/$verb-webtorrent"
