set -eu
case ${1-} in
    -w) [ "$#" -eq 4 ];role=connect;host=$3;port=$4 ;;
    -l) [ "$#" -eq 3 ];role=listen;host=$2;port=$3 ;;
    *) exec /usr/bin/nc "$@" ;;
esac
. "$LIB_DIR/utp/stream.sh"
utp_stream_exec "$UTP_TEST_ROOT/stream-$$" "$role" "$host" "$port" "$UTP_TEST_ROOT/udp"
