set -eu
cd "$(dirname "$0")/.."
DHT_TEST_TRANSPORT=utp;export DHT_TEST_TRANSPORT
dash test/dht-cli.sh
