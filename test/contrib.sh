set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-build.XXXXXXXX")
trap 'rm -rf "$work"' 0
. ./lib/native/c-source.sh
c_bytes=0
git ls-files --cached --others --exclude-standard -- bin script src lib test extensions > "$work/files"
while IFS= read -r file; do
    [ -f "$file" ] || continue
    case $file in
        */AGENTS.md) continue ;;
        bin/*|script/*)
            [ -x "$file" ] || fail "$file is not executable"
            [ "$(head -n 1 "$file")" = '#!/bin/sh' ] || fail "$file needs #!/bin/sh"
            case ${file##*/} in *.*) fail "$file has an extension" ;; esac
            [ "$(wc -l < "$file")" -le 3 ] || fail "$file is not a thin binding" ;;
        *.c)
            c_bytes=$((c_bytes + $(wc -c < "$file")))
            [ "$c_bytes" -lt 8192 ] || fail 'authored C reaches 8 KiB'
            [ ! -x "$file" ] || fail "$file is executable"
            c_source "$file" > "$work/source.c"
            dash ../shcc-cli/bin/cc -native -c "$work/source.c" -o "$work/check.o"
            continue ;;
        *.awk|*.h)
            [ ! -x "$file" ] || fail "$file is executable"
            continue ;;
        *.sh)
            [ ! -x "$file" ] || fail "$file is executable"
            case $(head -n 1 "$file") in '#!'*) fail "$file has a shebang" ;; esac ;;
        *) fail "$file is not shell code; review the consent rule" ;;
    esac
    dash -n "$file"
done < "$work/files"

# Check authored docs, not the owner's read-only originals or raw references.
for file in AGENTS.md README.md doc/*.md man/*.md src/AGENTS.md lib/AGENTS.md ref/AGENTS.md; do
    [ -f "$file" ] || fail "missing doc $file"

    awk '
        { line=$0
          while (match(line, /\]\([^)]*\)/)) {
              print substr(line, RSTART+2, RLENGTH-3)
              line=substr(line, RSTART+RLENGTH)
          }
        }
    ' "$file" | while IFS= read -r link; do
        case $link in http://*|https://*) continue ;; esac
        path=${link%%#*}
        if [ -z "$path" ]; then path=$file
        else path=$(dirname "$file")/$path
        fi
        [ -e "$path" ] || fail "$file links to missing $link"
        case $link in
            *\#*)
                anchor=${link#*#}
                [ -z "$anchor" ] && continue
                awk '/^#+ / {
                    sub(/^#+ /, ""); slug=tolower($0)
                    gsub(/[^a-z0-9 -]/, "", slug); gsub(/ /, "-", slug)
                    print slug
                }' "$path" | grep -Fx "$anchor" >/dev/null || fail "$file has missing anchor $link" ;;
        esac
    done
done
shasum -a 256 -c ref/SHA256SUMS
listed=$(sed 's/^[^ ]*  //' ref/SHA256SUMS | LC_ALL=C sort)
saved=$(find ref -type f ! -name .DS_Store ! -name AGENTS.md ! -name SOURCES ! -name UPSTREAM ! -name SHA256SUMS -print | LC_ALL=C sort)
[ "$listed" = "$saved" ] || fail 'source manifest omits or adds a file'
printf 'PASS: shell modes, syntax, thin bindings, doc links, and source hashes\n'
