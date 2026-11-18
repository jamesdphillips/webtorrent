set -eu
cd "$(dirname "$0")/.."
for check in contrib check-project-quotas quota-categories engine-default torrent-info \
    torrent-url magnet magnet-reject download tracker-response peer-download seed clock datagram dtls-handshake udp \
    udp-route dtls-relay sctp sctp-session sctp-tx sctp-retry sctp-rx \
    browser-receive dcep stun stun-reply; do
    dash "test/$check.sh"
done
