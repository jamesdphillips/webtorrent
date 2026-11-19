set -eu
UTP_ZERO=yes;UTP_HALF=yes;UTP_RELAY=yes
export UTP_ZERO UTP_HALF UTP_RELAY
dash "$(dirname "$0")/utp-stream.sh"
printf 'PASS: uTP waits through zero receive credit, probes after 15 seconds, and completes both directions\n'
