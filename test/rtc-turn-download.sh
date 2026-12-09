set -eu
cd "$(dirname "$0")/.."
RTC_TURN=yes;RTC_EXPECT_PMTU=yes;RTC_EXPECT_WIRE_MAP=yes
export RTC_TURN RTC_EXPECT_PMTU RTC_EXPECT_WIRE_MAP
set -- download v2
. ./test/rtc-magnet.sh
for phase in 1 2;do
    [ -f "$RTC_TURN_ROOT/server-$phase/deallocated" ]
    read -r contact <"$base/tracker/$phase/native-path"
    awk '$2==2048&&$3==2164{ok=1}END{exit !ok}' "$base/tracker/$phase/pmtu-${contact##*/}"
done
printf 'PASS: TURN v2 download, exact 40000 bytes, 2164-byte probe confirmation and graceful relay deletion\n'
