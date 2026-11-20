bin/webtorrent info "$fixtures/v2_multiple_files.torrent" > "$work/cancel.out" 2> "$work/cancel.error" & client=$!
tries=0
until [ -n "$(find "$TMPDIR" -type d -name 'webtorrent-merkle.*')" ];do
    tries=$((tries+1));[ "$tries" -lt 1000 ] && kill -0 "$client" 2>/dev/null;sleep .01
done
filter=$(ps -axo pid=,ppid= | awk -v parent="$client" '$2==parent{print $1;exit}')
[ -n "$filter" ]
kill -TERM "$client"
cancel_status=0;wait "$client" || cancel_status=$?;client=
[ "$cancel_status" -eq 143 ]
if kill -0 "$filter" 2>/dev/null;then exit 1;fi
filter=
[ ! -s "$work/cancel.out" ]
[ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ]
