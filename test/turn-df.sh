set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
    "$runner" test/turn-df-fields.sh
    for mode in support signed unsigned redirect;do
        TURN_DF_TEST=$mode ICE_PEER_SHELL=$runner "$runner" test/turn-base.sh
    done
done
