set -eu

source_file_max=4096
document_max=1024
document_excluded=glossary.md
agents_total_max=8192
source_total_max=598016
extension_total_max=262144
test_source_ratio=4
doc_source_ratio=2
data_source_max_ratio=16

cd "$(dirname "$0")/.."
git rev-parse --show-toplevel > /dev/null
failed=0

# Count tracked and unignored untracked files, using working-tree sizes.
# The optional second argument excludes matching names from the per-file limit.
# The optional third argument selects source or interface files in src/ and lib/.
sizes() {
    git ls-files --cached --others --exclude-standard -z -- "$1/" |
        xargs -0 sh -c '
            excluded=$1
            category=$2
            shift 2
            for file do
                case "$file" in
                    */AGENTS.md|*/check-project-quotas.sh|*/check-extension-quotas.sh) continue ;;
                esac
                kind=source
                case "$file" in
                    *.h|*.hh|*.hpp|*.hxx|*.H|*.d.ts|*.d.mts|*.d.cts|*.pyi|*.mli)
                        kind=interface ;;
                esac
                case "$category" in
                    source|interface) [ "$kind" = "$category" ] || continue ;;
                esac
                if [ -f "$file" ]; then
                    size=$(wc -c < "$file")
                    case "${file##*/}" in
                        $excluded) printf "%s 0\n" "$size" ;;
                        *) printf "%s %s\n" "$size" "$size" ;;
                    esac
                fi
            done
        ' sh "${2-}" "${3-}" | awk '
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

set -- $(sizes src '' source)
src=$1
limit 'largest src/ file' "$2" "$source_file_max"
set -- $(sizes lib '' source)
lib=$1
limit 'largest lib/ file' "$2" "$source_file_max"
source_size=$((src + lib))
limit 'src/ + lib/' "$source_size" "$source_total_max"

set -- $(sizes src '' interface)
interface_src=$1
limit 'largest src/ interface file' "$2" "$source_file_max"
set -- $(sizes lib '' interface)
interface_size=$((interface_src + $1))
limit 'largest lib/ interface file' "$2" "$source_file_max"
limit 'src/ + lib/ interfaces' "$interface_size" "$source_total_max"

. ./test/check-extension-quotas.sh
check_extensions
implementation_size=$((source_size+extension_source))
set -- $(sizes test)
limit 'test/' "$1" "$((implementation_size * test_source_ratio))"
limit 'largest test/ source file' "$2" "$source_file_max"
set -- $(sizes bin)
limit 'bin/' "$1" "$src"

limit 'largest bin/ source file' "$2" "$source_file_max"
set -- $(sizes script)
limit 'script/' "$1" "$src"
limit 'largest script/ source file' "$2" "$source_file_max"

set -- $(sizes doc "$document_excluded")
limit 'doc/' "$1" "$((implementation_size * doc_source_ratio))"
limit 'largest doc/ document' "$2" "$document_max"
set -- $(sizes man "$document_excluded")
limit 'man/' "$1" "$implementation_size"
limit 'largest man/ document' "$2" "$document_max"
set -- $(sizes data)
limit 'data/' "$1" "$((source_total_max * data_source_max_ratio))"

if [ "$failed" -ne 0 ]; then exit 1; fi
printf 'PASS: project quotas (src/ + lib/: source %s bytes; interfaces %s bytes)\n' \
    "$source_size" "$interface_size"
