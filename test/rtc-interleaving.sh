set -eu
cd "$(dirname "$0")/.."
case ${1-default} in
    default)
        unset CHANNEL_INTERLEAVING RTC_PEER_INTERLEAVING
        RTC_EXPECT_INTERLEAVING=1;export RTC_EXPECT_INTERLEAVING ;;
    fallback)
        CHANNEL_INTERLEAVING=yes;RTC_PEER_INTERLEAVING=no;RTC_EXPECT_INTERLEAVING=0
        export CHANNEL_INTERLEAVING RTC_PEER_INTERLEAVING RTC_EXPECT_INTERLEAVING ;;
    *) exit 2 ;;
esac
exec dash test/rtc-magnet-v2-download.sh
