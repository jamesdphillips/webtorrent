set -eu
PEX_OUT_WITHDRAW=yes dash "$(dirname "$0")/peer-download.sh" exchange
dash "$(dirname "$0")/peer-download.sh" private-exchange
printf 'PASS: outgoing IPv4/IPv6 PEX, dialed ports, minute-spaced withdrawal, self/private exclusion\n'
