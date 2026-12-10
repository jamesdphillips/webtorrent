set -eu
project=$1;helpers=$2
LIB_DIR=$project/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LIB_DIR ICE_ROOT LC_ALL
. "$ICE_ROOT/turn-session.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-turn-text.XXXXXXXX")
clean(){
 result=$?
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'TURN text model files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
. "$helpers/common.sh"
mkdir "$work/config"
awk 'BEGIN{for(i=1;i<=28;i++)printf "%c",0}' >"$work/server"
. "$helpers/admission.sh"
. "$helpers/fields.sh"
. "$helpers/challenge.sh"
. "$helpers/nonce.sh"
printf 'PASS: prepared TURN UTF8 byte admission, controls, realm scalar bounds, immutable credentials and challenge safety\n'
