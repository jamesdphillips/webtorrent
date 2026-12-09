# WebSocket is independently selectable; cold consumers need its TLS helper.
wss_config=$profiles_root/wss\ modules
cat "$publisher/data/profiles/bare" >"$wss_config"
printf 'ws\njson\n' >>"$wss_config"
for runner in dash /bin/sh;do
 case $runner in dash)tag=dash;;*)tag=system;;esac
 profile=wss
 "$runner" "$publisher/script/package-profile" "$wss_config" "$artifacts/$tag-wss.tar"
 tree=$profiles_root/consumers/$tag\ wss
 mkdir "$tree"
 tar -xf "$artifacts/$tag-wss.tar" -C "$tree"
 [ -d "$tree/lib/ws" ]&&[ -d "$tree/lib/json" ]&&[ ! -e "$tree/lib/rtc" ]
 [ -x "$tree/data/native/transport" ]&&[ -f "$tree/data/native/transport.meta" ]
 profile_consumer
 cmp "$profiles_root/dash-bare.json" "$profiles_root/$tag-wss.json"
done
[ ! -e "$profiles_root/sdk-calls" ]&&[ ! -e "$profiles_root/consumer-cache" ]
