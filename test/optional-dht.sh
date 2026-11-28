SEED_TEST_DHT=yes;export SEED_TEST_DHT
OPTIONAL_TEST_UTP=yes;export OPTIONAL_TEST_UTP
exec dash "$(dirname "$0")/optional-modules.sh" rtc sctp ice dtls ws dht
