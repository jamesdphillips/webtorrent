set -eu
cd "$(dirname "$0")/.."
dash test/seed-concurrent.sh
dash test/rtc-seed.sh
