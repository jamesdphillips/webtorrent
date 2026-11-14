set -eu

cd "$(dirname "$0")/.."
git rev-parse --show-toplevel > /dev/null
failed=0

# Count tracked and unignored untracked files, using working-tree sizes.
sizes() {
    git ls-files --cached --others --exclude-standard -z -- "$1/" |
        xargs -0 sh -c '
            for file do
                case "$file" in
                    */AGENTS.md|*/check-project-quotas.sh) continue ;;
                esac
                if [ -f "$file" ]; then wc -c < "$file"; fi
            done
        ' sh | awk '
            { total += $1; if ($1 > largest) largest = $1 }
            END { print total + 0, largest + 0 }
        '
}

limit() {
    if [ "$2" -gt "$3" ]; then
        printf 'FAIL: %s: %s bytes; maximum %s bytes\n' "$1" "$2" "$3"
        failed=1
    fi
}

agents_size=$(
    git ls-files --cached --others --exclude-standard -z -- ':(glob)**/AGENTS.md' |
        xargs -0 sh -c '
            for file do
                if [ -f "$file" ]; then wc -c < "$file"; fi
            done
        ' sh | awk '{ total += $1 } END { print total + 0 }'
)
limit 'AGENTS.md files' "$agents_size" 8192

set -- $(sizes src)
src=$1
limit 'largest src/ file' "$2" 4096
set -- $(sizes lib)
lib=$1
limit 'largest lib/ file' "$2" 4096
source_size=$((src + lib))
limit 'src/ + lib/' "$source_size" 65536
limit 'src/' "$src" "$lib"

set -- $(sizes test)
limit 'test/' "$1" "$((source_size * 4))"
limit 'largest test/ source file' "$2" 4096
set -- $(sizes bin)
limit 'largest bin/ source file' "$2" 4096

set -- $(sizes doc)
limit 'doc/' "$1" "$((source_size * 2))"
limit 'largest doc/ document' "$2" 8192
set -- $(sizes man)
limit 'man/' "$1" "$source_size"
limit 'largest man/ document' "$2" 8192
set -- $(sizes data)
limit 'data/' "$1" "$((65536 * 16))"

if [ "$failed" -ne 0 ]; then exit 1; fi
printf 'PASS: project quotas (src/ + lib/: %s bytes)\n' "$source_size"
