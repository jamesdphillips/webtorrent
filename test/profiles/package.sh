for runner in dash /bin/sh;do
 case $runner in dash)tag=dash;;*)tag=system;;esac
 for profile in bare default full;do
  "$runner" "$publisher/script/package-profile" "$profile" "$artifacts/$tag-$profile.tar"
  tree=$profiles_root/consumer\ stage
  mkdir "$tree"
  tar -xf "$artifacts/$tag-$profile.tar" -C "$tree"
  mv "$tree" "$profiles_root/consumers/$tag $profile"
  tree=$profiles_root/consumers/$tag\ $profile
  [ "$(find "$tree/bin" -type f | wc -l)" -eq 1 ]
  [ "$(find "$tree/script" -type f | wc -l)" -eq 3 ]
  [ ! -e "$tree/script/package-profile" ]&&[ ! -e "$tree/lib/profile" ]
  case $profile in
   bare)[ ! -e "$tree/lib/utp" ]&&[ ! -e "$tree/lib/dht" ]&&[ ! -e "$tree/lib/rtc" ];;
   default)[ -d "$tree/lib/utp" ]&&[ -d "$tree/lib/dht" ]&&[ ! -e "$tree/lib/rtc" ];;
   full)[ -d "$tree/lib/rtc" ]&&[ -d "$tree/lib/sctp" ]&&[ -d "$tree/lib/ice" ];;
  esac
  while read -r module;do diff -r "$publisher/lib/$module" "$tree/lib/$module";done <"$tree/data/modules"
  for file in bin/webtorrent src/cli.sh src/webtorrent.sh;do cmp "$publisher/$file" "$tree/$file";done
  for verb in download info seed;do
   cmp "$publisher/script/$verb-webtorrent" "$tree/script/$verb-webtorrent"
   cmp "$publisher/src/$verb-webtorrent.sh" "$tree/src/$verb-webtorrent.sh"
  done
  profile_consumer
  cmp "$profiles_root/dash-bare.json" "$profiles_root/$tag-$profile.json"
 done
done
[ ! -e "$profiles_root/sdk-calls" ]&&[ ! -e "$profiles_root/consumer-cache" ]
