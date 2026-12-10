set -eu
root=$(CDPATH= cd "$(dirname "$0")"&&pwd)
LC_ALL=C;export LC_ALL
[ ! -e "$root/results" ]||exit 2
mkdir "$root/results" "$root/cache" "$root/tmp"
for mode in before after;do
 for runner in dash /bin/sh;do
  case $runner in dash) name=dash;;*) name=sh;;esac
  logs=$root/results/$mode-$name
  mkdir "$logs" "$root/tmp/$mode-$name"
  XDG_CACHE_HOME=$root/cache/$mode-$name
  TMPDIR=$root/tmp/$mode-$name
  export XDG_CACHE_HOME TMPDIR
  printf 'START %s %s\n' "$mode" "$name"
  "$runner" "$root/cases.sh" "$root/$mode/project" "$logs" "$runner"
  printf 'PASS %s %s\n' "$mode" "$name"
 done
done
printf 'PASS: handshake416 native old/new sequential matrix\n'
