set -eu
LIB_DIR=$PWD/lib
. "$LIB_DIR/utp/stream.sh"
utp_stream_exec "$@"
