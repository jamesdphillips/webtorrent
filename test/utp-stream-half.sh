set -eu
UTP_HALF=yes;export UTP_HALF
dash "$(dirname "$0")/utp-stream.sh"
printf 'PASS: uTP peer waits for request EOF before sending its response\n'
