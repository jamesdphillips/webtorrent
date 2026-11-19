set -eu
UTP_RELAY=yes;export UTP_RELAY
dash "$(dirname "$0")/utp-stream.sh"
printf 'PASS: uTP stream recovers SYN, STATE, duplex DATA, FIN, and final ACK loss\n'
