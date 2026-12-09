set -eu
SEED_TEST_DHT=yes dash "$(dirname "$0")/optional-modules.sh" rtc sctp ice dtls ws dht utp
OPTIONAL_TEST_DHT=yes dash "$(dirname "$0")/optional-modules.sh" rtc sctp ice dtls ws utp
