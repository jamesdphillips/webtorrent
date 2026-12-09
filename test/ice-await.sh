set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do
for family in 4 6;do
 for role in controlling controlled;do
  for candidates in empty wrong-family;do
   AWAIT_FAMILY=$family AWAIT_ROLE=$role AWAIT_CANDIDATES=$candidates ICE_PEER_SHELL=$runner "$runner" test/ice-await/case.sh
  done
  AWAIT_FAMILY=$family AWAIT_ROLE=$role AWAIT_CANDIDATES=empty AWAIT_NEGATIVE=yes ICE_PEER_SHELL=$runner "$runner" test/ice-await/case.sh
 done
done
done
