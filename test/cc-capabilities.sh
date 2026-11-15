# Probe the required compiler without invoking a host C compiler.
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
cat >"$work/native.c" <<'C'
extern void *malloc(int size);
extern void free(void *p);
extern int write(int fd, void *data, int size);
extern int printf(char *format, ...);
int main(int argc, char **argv) {
    void *p;
    int n;
    if (argc != 2) return 2;
    p = malloc(1);
    if (p == 0) return 3;
    *(char *)p = 65;
    n = write(1, p, 1);
    free(p);
    if (n != 1) return 4;
    n = printf(argv[1], 1, 2, 3, 4, 5, 6, 7, 8, 9);
    if (n < 1) return 5;
    return 0;
}
C
dash "$cc" -native -c "$work/native.c" -o "$work/native.o"
dash "$cc" -native "$work/native.o" -lc -o "$work/native"
file "$work/native" | grep 'Mach-O.*arm64' >/dev/null
"$work/native" ' %d %d %d %d %d %d %d %d %d' >"$work/actual"
printf 'A 1 2 3 4 5 6 7 8 9' >"$work/expected"
cmp "$work/expected" "$work/actual"
printf 'PASS: required compiler supports native objects, library links, pointers, write, and variadic calls\n'
