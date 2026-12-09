set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
 for mode in marker TERM repeat early late late-update noack;do
  WS_STOP_SHELL=$runner "$runner" test/ws-stop.sh "$mode"
 done
done
