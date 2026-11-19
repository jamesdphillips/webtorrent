set -eu
UTP_CONGESTION=yes;export UTP_CONGESTION
dash "$(dirname "$0")/utp-loss.sh"
printf 'PASS: uTP congestion feedback on IPv4/IPv6 UDP loss and recovery\n'
