set -eu
MODEL_ROOT=$(CDPATH= cd -- "$(dirname "$0")"&&pwd)
LIB_DIR=${RTC_PROJECT:?}/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
EARLY_ROOT=$RTC_PROJECT/test/stun-wire
. "$ICE_ROOT/multi-helper.sh"
. "$LIB_DIR/ice/packet.sh"
. "$EARLY_ROOT/sign.sh"
. "$MODEL_ROOT/helpers.sh"
ICE_NOMINATION_POLICY=single;export ICE_NOMINATION_POLICY
agent=
trap 'if [ -n "$agent" ];then kill "$agent" 2>/dev/null||:;wait "$agent" 2>/dev/null||:;fi' 0
trap 'exit 143' HUP INT TERM
local_base=4:7f000001:8000:0;source=4:7f000001:9000:0
model_password=ownpassword0000000000000000
new_password=newpassword0000000000000000
tie=8000000000000000
. "$MODEL_ROOT/roles.sh"
. "$MODEL_ROOT/consent.sh"
. "$MODEL_ROOT/stranger.sh"
printf 'PASS: staged roles/bounds/matching replay and bound minimal consent (%s)\n' "${MODEL_SHELL-sh}"
