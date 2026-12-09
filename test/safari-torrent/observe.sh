set -eu
root=$1;owner=$2
. "$LIB_DIR/core/clock.sh"
. "$(dirname "$0")/diagnostic-snapshot.sh"
umask 077
out=$root/diagnostic;mkdir "$out"
printf 'Private read-only diagnostics; local names/addresses may be present. No raw SDP or key files copied.\n' >"$out/PRIVATE"
trap 'exit 143' HUP INT TERM
seen1=;seen2=;last1=-1000;last2=-1000;start1=;start2=
while kill -0 "$owner" 2>/dev/null;do
 now=$(transport_now "$root/tracker/clock")
 for phase in 1 2;do
  tracker=$root/tracker/$phase
  [ -f "$tracker/offer-ready" ]||continue
  case $phase in 1) seen=$seen1;last=$last1;start=$start1;namespace=rtc-metadata;;2) seen=$seen2;last=$last2;start=$start2;namespace=rtc;;esac
  if [ -z "$seen" ];then
   read -r offer_id <"$tracker/offer-id"
   for contact in "$root/cli-tmp"/webtorrent-info.*/"$namespace"/*/peers/*;do
    [ -f "$contact/offer-id" ]||continue
    [ "$(cat "$contact/offer-id")" = "$offer_id" ]||continue
    seen=$contact;start=$now;last=0
    printf '%s\n' "$seen" >"$tracker/native-path"
    diagnostic_snapshot "$seen" "$out/phase$phase/0" "$phase" 0
    : >"$root/phase$phase-ready"
    break
   done
  fi
  if [ -n "$seen" ]&&[ -d "$seen" ];then
   elapsed=$((now-start))
   if [ "$((elapsed-last))" -ge 1000 ];then
    diagnostic_snapshot "$seen" "$out/phase$phase/$elapsed" "$phase" "$elapsed"
    last=$elapsed
   fi
  elif [ -n "$seen" ]&&[ ! -f "$out/phase$phase/contact-removed" ];then
   printf '%s\n' "$now" >"$out/phase$phase/contact-removed"
  fi
  case $phase in 1) seen1=$seen;start1=$start;last1=$last;;2) seen2=$seen;start2=$start;last2=$last;;esac
 done
 [ ! -f "$root/cli.status" ]||break
 sleep .1
done
