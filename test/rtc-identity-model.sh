set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d /private/tmp/webtorrent-identity-model.XXXXXXXX)
trap 'rm -rf "$work"' 0
checks=0
for vector in same id fingerprint role actpass lowercase missing-id add-id remove-id legacy-tuple legacy-ice bad-id bad-pin duplicate-pin holdconn answer-actpass stale wrong-mid;do
 checks=$((checks+1));dir=$work/$vector;mkdir "$dir"
 {
  printf 'v=0\no=- 1 1 IN IP4 127.0.0.1\nm=application 4000 UDP/DTLS/SCTP webrtc-datachannel\nc=IN IP4 127.0.0.1\na=mid:0\na=setup:active\n'
  awk 'BEGIN{printf "a=fingerprint:sha-256 ";for(i=1;i<=32;i++)printf "%sAA",(i==1?"":":");printf "\n"}'
  case $vector in missing-id|add-id|legacy-tuple|legacy-ice) ;;*) printf 'a=tls-id:abcdefghijklmnopqrstuvwx\n';;esac
 } >"$dir/old"
 awk -v mode="$vector" '{
  if(/^o=/&&mode!="stale")$3=2
  if(/^a=tls-id:/&&mode=="id")$0="a=tls-id:zyxwvutsrqponmlkjihgfedcb"
  if(/^a=tls-id:/&&mode=="bad-id")$0="a=tls-id:short"
  if(/^a=tls-id:/&&mode=="remove-id")next
  if(/^a=fingerprint:/){
   if(mode=="fingerprint")gsub(/AA/,"BB")
   if(mode=="lowercase")gsub(/AA/,"aa")
   if(mode=="bad-pin")$0="a=fingerprint:sha-256 NOTHEX"
   if(mode=="duplicate-pin")print
  }
  if(/^a=setup:/){
   if(mode=="role")$0="a=setup:passive"
   if(mode=="actpass"||mode=="answer-actpass")$0="a=setup:actpass"
   if(mode=="holdconn")$0="a=setup:holdconn"
  }
  if(/^m=/&&mode=="legacy-tuple")$2=4001
  if(/^a=mid:/&&mode=="wrong-mid")$0="a=mid:other"
  print
 }END{if(mode=="add-id")print "a=tls-id:zyxwvutsrqponmlkjihgfedcb";if(mode=="legacy-ice")print "a=ice-ufrag:newufrag"}' "$dir/old" >"$dir/new"
 kind=offer;[ "$vector" != answer-actpass ]||kind=answer
 status=0;awk -v identity_plan="$dir/plan" -v client=no -v kind="$kind" -v change=restart -f lib/rtc/restart-validate.awk "$dir/old" "$dir/new"||status=$?
 case $vector in
  bad-*|duplicate-pin|holdconn|answer-actpass|stale|wrong-mid) [ "$status" != 0 ];[ ! -e "$dir/plan" ];;
  *)
   expected='0 no';case $vector in id|fingerprint|legacy-tuple) expected='1 no';;role) expected='1 yes';;esac
   [ "$status" = 0 ];[ "$(cat "$dir/plan")" = "$expected" ];;
 esac
done
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$ICE_ROOT/browser-description.sh"
. "$ICE_ROOT/browser-association-plan.sh"
. "$ICE_ROOT/browser-sdp-identity.sh"
root=$work/root;restart_stage=$work/stage;mkdir "$root" "$restart_stage"
printf '5000 65536\n' >"$root/sctp";cp "$root/sctp" "$restart_stage/sctp"
printf '5000\n' >"$restart_stage/local-port";printf '1 no\n' >"$restart_stage/identity-plan"
CHANNEL_LOCAL_PORT=5000;next_change=update
if browser_identity_plan offer;then exit 1;fi
[ ! -d "$restart_stage/identity" ];[ ! -f "$restart_stage/identity-change" ];[ "$(cat "$restart_stage/local-port")" = 5000 ]
browser_identity "$root"
shasum -a 256 "$root/key.pem" "$root/cert.pem" "$root/tls-id" >"$work/before"
printf '1\n' >"$root/dtls-connection"
browser_identity_plan offer
[ -f "$restart_stage/identity-change" ];[ -f "$restart_stage/identity/identity-ready" ]
shasum -a 256 "$root/key.pem" "$root/cert.pem" "$root/tls-id" >"$work/after"
cmp "$work/before" "$work/after"
! cmp -s "$root/cert.pem" "$restart_stage/identity/cert.pem"||exit 1
BROWSER_DTLS_ROLE=client
if browser_identity_plan answer;then exit 1;fi
printf 'PASS: identity/role/legacy SDP rules, malformed rejection, UDP restart requirement and staged keys (%s vectors plus plan checks)\n' "$checks"
