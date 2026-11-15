set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dtls.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
sdk=$(xcrun --show-sdk-path)
# SDK link stubs only; these links add no runtime dependency or install.
for framework in Security Network; do
    ln -s "$sdk/System/Library/Frameworks/$framework.framework/$framework.tbd" "$work/lib$framework.tbd"
done
../shcc-cli/bin/cc -native src/dtls-probe.c -L "$work" -lSecurity -lNetwork -o "$work/probe"
"$work/probe" 'DTLS range: %x..%x'
printf '\n'
otool -L "$work/probe"
printf 'PASS: OS DTLS 1.2 configuration; handshake not yet tested\n'
