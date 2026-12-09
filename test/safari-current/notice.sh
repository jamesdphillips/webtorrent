set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
[ "$#" = 3 ]||exit 2
case $1 in v4-dash|v6-system) root=$here/$1;;*) exit 2;;esac
case $2 in OPEN) ppid=50;;MESSAGE) ppid=53;;CLOSE) ppid=0;;*) exit 2;;esac
kind=$2;generation=$3
case $generation in 1|2) ;;*) exit 2;;esac
read -r serial <"$root/notice"
path=$root/messages/$(((serial-1)%64))
tries=0
until [ -f "$path.ready" ];do
 tries=$((tries+1));[ "$tries" -lt 900 ]||exit 1
 [ ! -f "$root/owner.status" ]||exit 1;sleep .1
done
read -r ready <"$path.ready"
read -r seen type sid protocol_id size label protocol extra <"$path.meta"
expected_label=$(printf 'reset-%s' "$generation"|od -An -v -tx1|tr -d ' \n')
[ "$ready:$seen:$type:$sid:$protocol_id:$label:$protocol:$extra" = "$serial:$serial:$kind:1:$ppid:$expected_label:-:" ]
if [ "$kind" = MESSAGE ];then
 [ "$size" = 16384 ];cmp "$root/browser-$generation.bin" "$path.data"
else [ "$size" = 0 ]&&[ ! -s "$path.data" ];fi
if [ "$kind" = OPEN ];then
 unordered=$((generation-1))
 [ "$(tail -1 "$path.meta")" = "mode $unordered 0" ]
fi
rm "$path.ready" "$path.meta" "$path.data"
"$here/command" "$1" consume "$serial"
printf '%s\n' "$((serial+1))" >"$root/notice"
printf 'PASS: %s generation%s %s stream1\n' "$1" "$generation" "$kind"
