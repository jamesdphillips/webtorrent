set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
runner=${CRYPTO_FILTER_SHELL-dash}
work=$(mktemp -d /private/tmp/webtorrent-crypto-filters.XXXXXXXX)
trap 'rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkdir "$work/temp";TMPDIR=$work/temp;export TMPDIR
"$runner" test/ice-packet.sh >"$work/published-stun.log" 2>&1
filter(){
 "$runner" -c '. "$LIB_DIR/ice/packet.sh";. "$LIB_DIR/rtc/cookie.sh";. "$LIB_DIR/rtc/turn-crypto.sh";"$@"' filter "$@"
}
reject(){
 if filter "$@" <"$input" >"$work/rejected" 2>"$work/error";then exit 1;fi
 [ ! -s "$work/rejected" ]
}
flip(){
 od -An -v -tu1 "$1"|awk -v at="$2" '{for(i=1;i<=NF;i++){n++;printf "%c",(n==at?($i+1)%256:$i)}}'
}
key=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
# Cookie format is a fixed 52-byte body plus a full SHA-256 MAC. OpenSSL is
# the independent expected-value boundary, rather than the production decoder.
awk 'BEGIN{for(i=0;i<52;i++)printf "%c",i*7%256}' >"$work/body"
openssl dgst -sha256 -hmac "$key" -binary "$work/body" >"$work/mac"
cat "$work/body" "$work/mac" >"$work/cookie-expected"
filter assoc_cookie_seal "$key" <"$work/body" >"$work/cookie"
cmp "$work/cookie-expected" "$work/cookie"
filter assoc_cookie_auth "$key" <"$work/cookie" >"$work/authenticated"
cmp "$work/body" "$work/authenticated"
flip "$work/cookie" 84 >"$work/bad";input=$work/bad;reject assoc_cookie_auth "$key"
flip "$work/cookie" 1 >"$work/bad";reject assoc_cookie_auth "$key"
dd if="$work/cookie" of="$work/bad" bs=1 count=83 2>/dev/null;reject assoc_cookie_auth "$key"
cat "$work/cookie" >"$work/bad";printf X >>"$work/bad";reject assoc_cookie_auth "$key"
# Construct minimal TURN Allocate requests independently: fixed STUN header,
# one integrity attribute, a known key, and OpenSSL's digest or permitted prefix.
for algorithm in sha1 sha256;do
 sizes=20;attribute=8
 [ "$algorithm" != sha256 ]||{ sizes='16 20 24 28 32';attribute=28; }
 for size in $sizes;do
  awk -v size="$size" -v attribute="$attribute" 'BEGIN{
   printf "%c%c%c%c%c%c%c%c",0,3,int((size+4)/256),(size+4)%256,33,18,164,66
   for(i=0;i<12;i++)printf "%c",i
   printf "%c%c%c%c",0,attribute,0,size
   for(i=0;i<size;i++)printf "%c",0
  }' >"$work/unsigned"
  dd if="$work/unsigned" of="$work/header" bs=20 count=1 2>/dev/null
  openssl dgst "-$algorithm" -mac HMAC -macopt "hexkey:$key" -binary "$work/header" >"$work/mac"
  cp "$work/unsigned" "$work/expected"
  dd if="$work/mac" of="$work/expected" bs=1 seek=24 count="$size" conv=notrunc 2>/dev/null
  filter turn_crypto seal "$key" "$algorithm" <"$work/unsigned" >"$work/sealed"
  cmp "$work/expected" "$work/sealed"
  filter turn_crypto auth "$key" "$algorithm" <"$work/expected" >"$work/authenticated"
  cmp "$work/expected" "$work/authenticated"
  flip "$work/expected" 25 >"$work/bad";input=$work/bad;reject turn_crypto auth "$key" "$algorithm"
 done
done
# A valid digest prefix cannot rescue an illegal SHA-256 attribute length.
for size in 12 18 36;do
 awk -v size="$size" 'BEGIN{
  printf "%c%c%c%c%c%c%c%c",0,3,0,size+4,33,18,164,66
  for(i=0;i<12;i++)printf "%c",i
  printf "%c%c%c%c",0,28,0,size
  for(i=0;i<size;i++)printf "%c",0
 }' >"$work/bad"
 dd if="$work/bad" of="$work/header" bs=20 count=1 2>/dev/null
 openssl dgst -sha256 -mac HMAC -macopt "hexkey:$key" -binary "$work/header" >"$work/mac"
 dd if="$work/mac" of="$work/bad" bs=1 seek=24 count="$size" conv=notrunc 2>/dev/null
 input=$work/bad;reject turn_crypto auth "$key" sha256
done
[ -z "$(find "$work/temp" ! -path "$work/temp" -print)" ]
printf 'PASS: published SHA-1, complete cookie MAC, TURN full/truncated MACs, changed prefixes and invalid lengths\n'
