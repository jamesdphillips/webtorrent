set -eu

source_file_max=4096
document_max=1024
document_excluded=glossary.md
agents_total_max=8192
source_total_max=65536
test_source_ratio=4
doc_source_ratio=2
data_source_max_ratio=16

cd "$(dirname "$0")/.."
git rev-parse --show-toplevel > /dev/null
failed=0

# Count tracked and unignored untracked files, using working-tree sizes.
# The optional second argument excludes matching names from the per-file limit.
sizes() {
    git ls-files --cached --others --exclude-standard -z -- "$1/" |
        xargs -0 sh -c '
            excluded=$1
            shift
            for file do
                case "$file" in
                    */AGENTS.md|*/check-project-quotas.sh) continue ;;
                esac
                if [ -f "$file" ]; then
                    size=$(wc -c < "$file")
                    case "${file##*/}" in
                        $excluded) printf "%s 0\n" "$size" ;;
                        *) printf "%s %s\n" "$size" "$size" ;;
                    esac
                fi
            done
        ' sh "${2-}" | awk '
            { total += $1; if ($2 > largest) largest = $2 }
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
limit 'AGENTS.md files' "$agents_size" "$agents_total_max"

set -- $(sizes src)
src=$1
limit 'largest src/ file' "$2" "$source_file_max"
set -- $(sizes lib)
lib=$1
limit 'largest lib/ file' "$2" "$source_file_max"
source_size=$((src + lib))
limit 'src/ + lib/' "$source_size" "$source_total_max"
limit 'src/' "$src" "$lib"

set -- $(sizes test)
limit 'test/' "$1" "$((source_size * test_source_ratio))"
limit 'largest test/ source file' "$2" "$source_file_max"
set -- $(sizes bin)
limit 'largest bin/ source file' "$2" "$source_file_max"

set -- $(sizes doc "$document_excluded")
limit 'doc/' "$1" "$((source_size * doc_source_ratio))"
limit 'largest doc/ document' "$2" "$document_max"
set -- $(sizes man "$document_excluded")
limit 'man/' "$1" "$source_size"
limit 'largest man/ document' "$2" "$document_max"
set -- $(sizes data)
limit 'data/' "$1" "$((source_total_max * data_source_max_ratio))"

if [ "$failed" -ne 0 ]; then exit 1; fi
printf 'PASS: project quotas (src/ + lib/: %s bytes)\n' "$source_size"
