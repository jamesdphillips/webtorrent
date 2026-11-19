set -eu
cd "$(dirname "$0")/.."
SEED_SECOND_TRANSPORT=utp;export SEED_SECOND_TRANSPORT
dash test/seed-concurrent.sh
