set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. lib/ice/hosts.sh
. test/ice-hosts-fixture.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-ice-hosts.XXXXXXXX")
trap 'rm -rf "$work"' 0
awk -f lib/ice/address.awk -f test/ice-host-address.awk /dev/null
ice_hosts_fixture > "$work/input"
ice_host_plan 2 < "$work/input" > "$work/plan"
awk -f test/ice-host-plan.awk "$work/plan"
# Forbidden addresses and tracking addresses on a different-length prefix stay out.
if grep -E 'fffe|fe80|fec0|192.0.2.[23] |::40 |::50 |::60 |::70 |::80 |::90 ' "$work/plan";then exit 1;fi
for invalid in 0 257 x 01 '';do
    if ice_host_plan "$invalid" < "$work/input" > "$work/out";then exit 1;fi
    [ ! -s "$work/out" ]
done
if ice_host_plan 256 < "$work/input" > "$work/out" 2> "$work/error";then exit 1;fi
[ ! -s "$work/out" ];grep 'Too many host candidates' "$work/error" >/dev/null
awk 'BEGIN{print "en0: flags=1<UP>";for(i=1;i<=257;i++)printf " inet 10.0.%d.%d netmask 0xffffffff\n",int(i/256),i%256}' > "$work/many"
if ice_host_plan 1 < "$work/many" > "$work/out" 2> "$work/error";then exit 1;fi
[ ! -s "$work/out" ];grep 'Too many interface addresses' "$work/error" >/dev/null
# Same host IP across components and interfaces keeps one foundation.
printf 'en0: flags=1<UP>\n inet 10.0.0.1\nen1: flags=1<UP>\n inet 10.0.0.1\n' > "$work/same"
ice_host_plan 2 < "$work/same" > "$work/out"
awk 'NF!=6{exit 1} NR==1{f=$1} $1!=f{exit 1} END{if(NR!=4)exit 1}' "$work/out"
printf 'PASS: host filtering, privacy-prefix overlap, family interleaving, exact unique priorities, shared foundations and bounded plans\n'
