set -eu
cd "$(dirname "$0")/.."
DHT_WORKER_SHELL=/bin/sh dash test/dht-worker.sh
