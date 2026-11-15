set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-block.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
../shcc-cli/bin/cc -native lib/os-block.c src/block-probe.c -lffi -o "$work/probe"
"$work/probe" block_probe_call block_probe_complete
otool -L "$work/probe"
printf 'PASS: OS callback dispatch and Boolean completion, without another compiler\n'
