set -eu
cd "$(dirname "$0")/.."
if [ -z "${TURN_TLS_ARCHIVE-}" ];then
 printf 'SKIP: trusted TURN TLS checks need an explicit certificate/key archive and chain\n'
 exit 0
fi
[ -n "${TURN_TLS_PASSWORD-}" ]&&[ -n "${TURN_TLS_KEY_ENTRY-}" ]||{
 printf 'TURN_TLS_PASSWORD and TURN_TLS_KEY_ENTRY are required\n' >&2;exit 2;
}
for file in "$TURN_TLS_ARCHIVE" "${TURN_TLS_CERT-}" "${TURN_TLS_CHAIN-}";do
 case $file in /*) ;;*) printf 'TURN TLS input paths must be absolute\n' >&2;exit 2;;esac
 [ -r "$file" ]||{ printf 'Unreadable TURN TLS input: %s\n' "$file" >&2;exit 2; }
done
export TURN_TLS_ARCHIVE TURN_TLS_PASSWORD TURN_TLS_KEY_ENTRY TURN_TLS_CERT TURN_TLS_CHAIN
for runner in dash /bin/sh;do
 host=127.0.0.1;[ "$runner" != /bin/sh ]||host=::1
 for mode in change keep reject;do
  peer=yes;alternate=second.localhost.direct
  [ "$mode" != reject ]||{ peer=no;alternate=wrong.invalid; }
  TURN_DF_TEST=support TURN_BASE_EXPIRE=no ICE_PEER_SHELL=$runner TURN_FIXTURE_CONTROL_HOST=$host TURN_FIXTURE_RELAY_HOST=$host TURN_FIXTURE_PEER_HOST=$host TURN_TLS_NAME=$mode TURN_TLS_ALT_NAME=$alternate TURN_TCP_PEER=$peer "$runner" test/turn-tls-run.sh
 done
done
