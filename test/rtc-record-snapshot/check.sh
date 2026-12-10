set -eu
cd "$(dirname "$0")/../.."
sdk=$PWD;mode=$1;work=$2
mkdir "$work"
source_file=$work/source;snapshot=$work/snapshot
: >"$work/pumps"
record() {
 awk -v n="$1" -v newline="$2" -v reset="${3-1}" -v queue="${4-0}" 'BEGIN{for(i=1;i<=n;i++)printf "%s%d",(i==1?"":" "),(i==21?reset:(i==2?queue:0));if(newline)print ""}'
}
fill() { printf 'pump\n' >>"$work/pumps";record "$fields" 1 >"$source_file"; }
fail() { printf 'pump\n' >>"$work/pumps";return 7; }
. ./test/rtc-record-snapshot.sh
fields=26;pump=fill
case $mode in
 empty|callback-fail|deadline|owner|io) : >"$source_file" ;;
 partial) record 25 1 >"$source_file" ;;
 unterminated) record 26 0 >"$source_file" ;;
 stats) fields=8;record 8 0 >"$source_file" ;;
 stable|wc-fail|awk-fail) record 26 1 >"$source_file" ;;
 wrong-flags) record 26 1 0 >"$source_file" ;;
 wrong-queue) record 26 1 1 1 >"$source_file" ;;
 *) exit 2 ;;
esac
case $mode in
 callback-fail) pump=fail ;;
 wc-fail) wc(){ return 2; } ;;
 awk-fail) awk(){ return 2; } ;;
 deadline|owner|io)
  LIB_DIR=$sdk/lib;PROJECT_TEST_ROOT=$sdk/test
  . ./test/rtc-channel-pair.sh
  deadline=100;left=$$;right=$$
  transport_now(){ printf '0\n'; }
  case $mode in
   deadline) transport_now(){ printf '200\n'; } ;;
   owner) left=2147483647 ;;
   io) mkdir "$work/a";printf 'x' >"$work/a/wire" ;;
  esac
  pump=pair_pump ;;
esac
rtc_record_snapshot "$source_file" "$snapshot" "$fields" "$pump"
: >"$work/copied"
case $mode in
 wrong-flags) awk '$21==1{ok=1}END{exit !ok}' "$snapshot" ;;
 wrong-queue) awk '$2==0{ok=1}END{exit !ok}' "$snapshot" ;;
esac
: >"$source_file"
[ "$(wc -l <"$snapshot")" -eq 1 ]
awk -v fields="$fields" 'NR==1&&NF==fields{ok=1}END{exit !(NR==1&&ok)}' "$snapshot"
: >"$work/returned"
