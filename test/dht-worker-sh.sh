set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
DHT_WORKER_SHELL=/bin/sh dash test/dht-worker.sh
