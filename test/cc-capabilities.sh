# Probe the required compiler without falling back to a host compiler.
set -eu
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-cc.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
cc=$ROOT/../shcc-cli/bin/cc
printf 'int main(void) { return 42; }\n' >"$work/basic.c"
dash "$cc" "$work/basic.c" -o "$work/basic"
status=0
dash "$work/basic" || status=$?
[ "$status" -eq 42 ]
[ "$(head -n 1 "$work/basic")" = '#!/bin/sh' ]
printf 'PASS: required compiler builds and runs shell/awk output\n'
printf 'extern int write(int fd, char *data, int size);\nint main(void) { char c; c = 65; return write(1, &c, 1); }\n' >"$work/io.c"
if dash "$cc" "$work/io.c" -o "$work/io" 2>"$work/error"; then
    printf 'AVAILABLE: write can link; revisit native engine plan\n'
else
    cat "$work/error" >&2
    grep -F 'undefined function: write' "$work/error" >/dev/null
    printf 'UNAVAILABLE: native write linkage\n'
fi
printf 'int main(void) { return 0; }\n' >"$work/link.c"
if dash "$cc" "$work/link.c" -ltorrent-rasterbar -o "$work/link" 2>"$work/error"; then
    printf 'AVAILABLE: library flag; revisit native engine plan\n'
else
    cat "$work/error" >&2
    grep -F 'unsupported option: -ltorrent-rasterbar' "$work/error" >/dev/null
    printf 'UNAVAILABLE: native library link flag\n'
fi
