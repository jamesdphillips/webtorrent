set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
case ${1-} in v4-dash|v6-system) root=$here/$1;;*) exit 2;;esac
shift
[ "$#" -gt 0 ]&&[ -d "$root/commands" ]||exit 1
read -r request <"$root/request"
printf '%s\n' "$*" >"$root/commands/.next"
mv "$root/commands/.next" "$root/commands/$request"
tries=0
until [ -f "$root/responses/$request" ];do
 tries=$((tries+1));[ "$tries" -lt 900 ]||exit 1
 [ ! -f "$root/owner.status" ]||exit 1;sleep .1
done
[ "$(cat "$root/responses/$request")" = ACCEPTED ]||exit 1
printf '%s\n' "$((request+1))" >"$root/request"
