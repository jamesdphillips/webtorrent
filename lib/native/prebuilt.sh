native_prebuilt_hit() {
 [ -f "$native_bundle" ]&&[ ! -L "$native_bundle" ]&&[ -x "$native_bundle" ]||return 1
 [ -f "$native_bundle.meta" ]&&[ ! -L "$native_bundle.meta" ]||return 1
 read -r native_source native_min native_os native_arch native_hash native_extra <"$native_bundle.meta"||return 1
 [ -z "$native_extra" ]&&[ "$native_os $native_arch" = "$(uname -sm)" ]||return 1
 [ "${#native_source}:${#native_hash}" = 64:64 ]||return 1
 case $native_source$native_hash in *[!0-9a-f]*) return 1;;esac
 [ "$(native_source_key portable)" = "$native_source" ]&&[ "$(native_digest "$native_bundle")" = "$native_hash" ]||return 1
 native_host=$(sw_vers -productVersion)||return 1
 awk -v host="$native_host" -v min="$native_min" 'BEGIN {
  if(host !~ /^[0-9]+(\.[0-9]+){0,2}$/ || min !~ /^[0-9]+(\.[0-9]+){0,2}$/)exit 1
  split(host,h,".");split(min,m,".")
  for(i=1;i<=3;i++){if(h[i]+0>m[i]+0)exit 0;if(h[i]+0<m[i]+0)exit 1}
 }' ||return 1
 native_cached=$native_bundle
}
