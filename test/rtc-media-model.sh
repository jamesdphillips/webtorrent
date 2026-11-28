set -eu
cd "${RTC_PROJECT-$(dirname "$0")/..}"
work=$(mktemp -d /private/tmp/webtorrent-media-model.XXXXXXXX)
trap 'rm -rf "$work"' 0
printf 'v=0\no=- 12 7 IN IP4 0.0.0.0\ns=-\nt=0 0\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\na=mid:0\n' >"$work/old"
checks=0
for vector in minimal mid ignored-attrs stale wrong-session wrong-mid empty-mid duplicate-mid leading-zero nonzero two-media missing-format missing-origin bad-origin bad-version missing-title missing-timing changed-timing;do
 checks=$((checks+1))
 awk -v mode="$vector" '{
  if(/^o=/){
   if(mode=="missing-origin")next
   if(mode!="stale")$3=8
   if(mode=="wrong-session")$2=13
   if(mode=="bad-origin")$3="x"
  }
  if(/^v=/&&mode=="bad-version")$0="v=1"
  if(/^s=/&&mode=="missing-title")next
  if(/^t=/){if(mode=="missing-timing")next;if(mode=="changed-timing")$0="t=1 2"}
  if(/^m=/){
   $2=0
   if(mode=="leading-zero")$2="00"
   if(mode=="nonzero")$2=9
   if(mode=="missing-format")$0="m=application 0 UDP/DTLS/SCTP"
   if(mode=="two-media")print
  }
  if(/^a=mid:/){
   if(mode=="minimal")next
   if(mode=="wrong-mid")$0="a=mid:wrong"
   if(mode=="empty-mid")$0="a=mid:"
   if(mode=="duplicate-mid")print
  }
  print
 }END{if(mode=="ignored-attrs")print "a=sctp-port:no\na=fingerprint:unknown bad"}' "$work/old" >"$work/new"
 status=0
 awk -v change=remove -v kind=answer -f lib/rtc/restart-validate.awk "$work/old" "$work/new" >"$work/plan"||status=$?
 case $vector in minimal|mid|ignored-attrs)
  [ "$status" = 0 ];[ "$(sed -n '1p' "$work/plan")" = 'UDP/DTLS/SCTP webrtc-datachannel 0' ];[ "$(sed -n '2p' "$work/plan")" = 't=0 0' ];;
 *) [ "$status" != 0 ];;esac
done
printf 'PASS: rejected-media SDP origin/version, optional attributes, MID, canonical zero, media count, format and timing (%s vectors)\n' "$checks"
