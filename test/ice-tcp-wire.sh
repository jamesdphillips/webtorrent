set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
for runner in dash /bin/sh;do
    "$runner" test/tcp-frame-codec.sh
    "$runner" test/tcp-frame-send.sh
    for host in 127.0.0.1 ::1;do
        for binding in default bound;do
            ICE_PEER_SHELL=$runner TCP_FRAME_HOST=$host TCP_FRAME_BIND=$binding "$runner" test/tcp-frame-native.sh
        done
    done
    for control in 127.0.0.1 ::1;do
        for relay in 127.0.0.1 ::1;do
            family=4;[ "$relay" != ::1 ]||family=6
            printf 'TURN TCP: %s control=%s relay=%s\n' "$runner" "$control" "$relay"
            ICE_PEER_SHELL=$runner TURN_FIXTURE_CONTROL_HOST=$control TURN_FIXTURE_RELAY_HOST=$relay \
                TURN_FIXTURE_PEER_HOST=$relay TURN_RELAY_FAMILY=$family "$runner" test/turn-tcp-base.sh
        done
    done
done
