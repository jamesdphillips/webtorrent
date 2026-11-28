set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d /private/tmp/webtorrent-retire-metadata.XXXXXXXX)
trap 'rm -rf "$work"' 0
peer_root=$work/peers;path=$peer_root/1
mkdir -p "$path/base1"
printf 'offer\n' >"$path/signal-role";: >"$work/slot1"
printf 'expired\n' >"$path/consent-ended"
printf '1234 4:7f000001:1000:0 4:7f000001:2000:0\n' >"$path/consent-path"
printf '1234\n' >"$path/base1/consent-until";: >"$path/base1/consent-stopped"
printf 'no\n' >"$path/dtls-client";: >"$path/dtls-started"
printf 'private payload stays out of failure metadata' >"$path/app.out"
awk 'BEGIN{for(i=0;i<5000;i++)printf "%c",65+i%26}' >"$path/consent-sent"
tail -c 4096 "$path/consent-sent" >"$work/expected"
size=$(wc -c <"$path/app.out")
peer_offer_clear(){ :; }
. ./lib/ws/peer-retire.sh
(exit 7) &peer_pid=$!
jobs=$peer_pid;peer_token=1;peer_slot=1
peer_slot_reap
[ ! -d "$path" ];[ ! -f "$work/slot1" ];[ -z "$jobs" ]
[ "$(cat "$peer_root/last-failed/peer")" = '1 7' ]
[ "$(cat "$peer_root/last-failed/consent-ended")" = expired ]
[ "$(cat "$peer_root/last-failed/consent-until")" = 1234 ]
[ -f "$peer_root/last-failed/consent-stopped" ];[ -f "$peer_root/last-failed/dtls-started" ]
[ "$(cat "$peer_root/last-failed/dtls-client")" = no ]
[ "$(cat "$peer_root/last-failed/app-bytes")" -eq "$size" ]
[ ! -e "$peer_root/last-failed/app.out" ]
cmp "$work/expected" "$peer_root/last-failed/consent-sent"
printf 'PASS: failed peer retains bounded consent/DTLS startup metadata and byte counts without plaintext payload\n'
