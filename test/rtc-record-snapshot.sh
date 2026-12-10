# Copy one complete published record before checking its values.
rtc_record_snapshot() {
 while :;do
  [ -f "$1" ]||return 1
  cat "$1" >"$2"||return 1
  snapshot_lines=$(wc -l <"$2")||return 1
  if [ "$snapshot_lines" -eq 1 ];then
   snapshot_status=0
   awk -v fields="$3" 'NR==1&&NF==fields{ok=1}END{exit !(NR==1&&ok)}' "$2"||snapshot_status=$?
   case $snapshot_status in 0) return 0;;1) ;;*) return 1;;esac
  fi
  "$4"||return 1
 done
}
