profile_reject() {
 if dash "$publisher/script/package-profile" "$1" "$artifacts/rejected.tar" >"$profiles_root/reject.out" 2>"$profiles_root/reject.error";then
  printf 'Unexpected profile success: %s\n' "$1" >&2;exit 1
 fi
 [ ! -e "$artifacts/rejected.tar" ]
 [ -z "$(find "$artifacts" -name '.webtorrent-profile.*' -print)" ]
}
profile_padding() {
 awk -v bytes="$1" -v suffix="$2" -v dir="$publisher/lib/sample" 'BEGIN{
  for(i=1;bytes>0;i++){
   n=bytes>4096?4096:bytes;file=dir "/padding-" i "." suffix
   printf "%*s",n,"" >file;close(file);bytes-=n
  }
 }'
}
profile_unpad(){ rm "$publisher/lib/sample/"padding-*; }
