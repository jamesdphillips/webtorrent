set -eu
source_file_max=4096
document_max=1024
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
git rev-parse --show-toplevel > /dev/null
. ./test/module-quotas.sh
failed=0
sizes() {
    git ls-files --cached --others --exclude-standard -z -- "$1/" |
        xargs -0 sh -c '
            excluded=$1
            category=$2
            shift 2
            for file do
                case "$file" in
                    */AGENTS.md|*/check-project-quotas.sh|*/module-quotas.sh) continue ;;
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

set -- $(sizes src '' source); source_size=$1; cli_size=$1
set -- $(sizes lib '' source); source_size=$((source_size+$1))
set -- $(sizes src '' interface); interface_size=$1
set -- $(sizes lib '' interface); interface_size=$((interface_size+$1))
covered_source=0; covered_interfaces=0; source_budget=0; roots=' '
while read -r module directory budget; do
    case $directory in src|lib/*) ;; *) printf 'FAIL: invalid module root\n'; exit 1 ;; esac
    case ${directory#lib/} in */*) printf 'FAIL: nested module root\n'; exit 1 ;; esac
    case $roots in *" $directory "*) printf 'FAIL: repeated module root\n'; exit 1 ;; esac
    roots="$roots$directory "
    case $budget in ''|*[!0-9]*) printf 'FAIL: invalid module budget\n'; exit 1 ;; esac
    [ "$budget" -gt 0 ] && [ "$budget" -le 20480 ] || { printf 'FAIL: module budget exceeds 20 KiB\n'; exit 1; }
    set -- $(sizes "$directory" '' source)
    implementation=$1
    covered_source=$((covered_source+$1))
    limit "$module source" "$1" "$budget"
    limit "$module source file" "$2" "$source_file_max"
    set -- $(sizes "$directory" '' interface)
    covered_interfaces=$((covered_interfaces+$1))
    limit "$module interfaces" "$1" "$budget"
    limit "$module interface file" "$2" "$source_file_max"
    source_budget=$((source_budget+budget))
    printf 'MODULE: %s source %s; interfaces %s; quota %s each\n' "$module" "$implementation" "$1" "$budget"
done <<EOF_MODULES
$module_quotas
EOF_MODULES
[ "$covered_source" -eq "$source_size" ] && [ "$covered_interfaces" -eq "$interface_size" ] || {
    printf 'FAIL: source or interfaces outside declared modules\n'; failed=1
}
set -- $(sizes test)
limit 'test/' "$1" "$((source_size*4))"
limit 'largest test/ source file' "$2" "$source_file_max"
set -- $(sizes bin)
limit 'bin/' "$1" "$cli_size"
limit 'largest bin/ source file' "$2" "$source_file_max"
set -- $(sizes doc glossary.md)
limit 'doc/' "$1" "$((source_size*2))"
limit 'largest doc/ document' "$2" "$document_max"
set -- $(sizes man glossary.md)
limit 'man/' "$1" "$source_size"
limit 'largest man/ document' "$2" "$document_max"
set -- $(sizes data)
limit 'data/' "$1" "$((source_budget*16))"
agents_size=$(git ls-files --cached --others --exclude-standard -z -- ':(glob)**/AGENTS.md' |
    xargs -0 sh -c 'for file do [ ! -f "$file" ] || wc -c < "$file"; done' sh |
    awk '{n+=$1}END{print n+0}')
limit 'AGENTS.md files' "$agents_size" 8192
[ "$failed" -eq 0 ] || exit 1
printf 'PASS: module quotas (source %s; interfaces %s; budget %s each)\n' "$source_size" "$interface_size" "$source_budget"
