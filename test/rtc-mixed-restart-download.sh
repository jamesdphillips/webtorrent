RTC_ICE_TCP=no;RTC_ICE_MIXED=yes;RTC_TCP_RESTART=yes;RTC_TCP_HOST=127.0.0.1
export RTC_ICE_TCP RTC_ICE_MIXED RTC_TCP_RESTART RTC_TCP_HOST
set -- download v2
. "$(dirname "$0")/rtc-magnet.sh"
