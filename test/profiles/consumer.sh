profile_consumer() (
 trap - 0
 LIB_DIR=$tree/lib;export LIB_DIR
 PATH=$profiles_root/shims:$original_path;export PATH
 PROFILE_SDK_CALLS=$profiles_root/sdk-calls;export PROFILE_SDK_CALLS
 XDG_CACHE_HOME=$profiles_root/consumer-cache;export XDG_CACHE_HOME
 [ ! -e "$tree/../shcc-cli" ]
 "$runner" "$tree/bin/webtorrent" info "$profiles_root/file.torrent" >"$profiles_root/$tag-$profile.json" 2>"$profiles_root/info.error"
 jq -e '.Name=="tiny" and .Files[0].Length==2 and .Files[0].Path[0]=="tiny"' "$profiles_root/$tag-$profile.json" >/dev/null
 [ ! -s "$profiles_root/info.error" ]
 . "$LIB_DIR/native/build-datagram.sh"
 build_datagram "$profiles_root/$tag-$profile-udp"
 "$profiles_root/$tag-$profile-udp" >"$profiles_root/clock"
 [ "$(wc -c <"$profiles_root/clock")" -eq 8 ]
 targets=datagram
 if [ "$profile" = full ];then
  . "$LIB_DIR/native/build-transport.sh"
  build_transport "$profiles_root/$tag-$profile-tls"
  "$profiles_root/$tag-$profile-tls" >"$profiles_root/clock"
  [ "$(wc -c <"$profiles_root/clock")" -eq 8 ]
  targets="$targets transport"
 fi
 . "$LIB_DIR/native/cache-key.sh"
 work=$profiles_root/key;mkdir -p "$work"
 key=$(native_source_key portable)
 for target in $targets;do
  binary=$tree/data/native/$target
  read -r source minimum os arch hash <"$binary.meta"
  [ "$source" = "$key" ]&&[ "$hash" = "$(native_digest "$binary")" ]
  [ "$os $arch" = "$(uname -sm)" ]
 done
)
