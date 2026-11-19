# The live seed must not publish contacts or forward PEX for private metadata.
kill "$recipient" "$seed";wait "$recipient" || :;wait "$seed" || :;recipient=;seed=
dd if="$work/info" bs=1 count="$(($(wc -c < "$work/info")-1))" 2>/dev/null > "$work/private-info"
printf '7:privatei1ee' >> "$work/private-info"
{ printf d4:info;cat "$work/private-info";printf e; } > "$work/private.torrent"
bin/webtorrent seed "$work/private.torrent" --out "$work/seed" --port "$port" > "$work/out" 2> "$work/error" & seed=$!
tries=0
until grep 'seeding TCP' "$work/error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
root=$(dirname "$(find "$work/temp" -name tcp-ready)")
dash test/pex-live-client.sh "$port" "$work/private-info" "$work/private" 127.0.0.1 6881 17 > "$work/private.log" 2>&1 & recipient=$!
tries=0
until [ -s "$work/private/map" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
od -An -v -tu1 "$work/private/map" > "$work/bytes"
awk -f lib/core/bencode.awk -f /dev/stdin "$work/bytes" <<'AWK'
END{
    if(b_bytes[1]!=20 || b_bytes[2]!=0)exit 1
    b_pos=3;r=b_parse(0);m=b_field[r,"m"]
    if(b_pos!=b_size+1 || b_field[m,"ut_pex"])exit 1
}
AWK
sleep 2
[ ! -s "$root/pex-live" ] && [ ! -e "$work/private/updates" ]
kill -0 "$recipient"
