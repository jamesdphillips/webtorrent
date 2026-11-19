set -eu
cd "$(dirname "$0")/.."
awk -f lib/core/rto.awk -f - <<'AWK'
function check(ok,label){if(!ok){print "FAIL: " label > "/dev/stderr";exit 1}}
BEGIN{
    check(rto_sample(u,100,500,60000,0) && u["srtt"]==100 && u["var"]==50 && u["rto"]==500,"uTP initial floor")
    check(rto_sample(s,100,1000,60000,1) && s["rto"]==1000,"SCTP initial floor")
    check(rto_sample(u,200,500,60000,0) && u["srtt"]==112.5 && u["var"]==62.5,"second RTT sample")
    check(rto_sample(u,1000,500,60000,0) && u["srtt"]==223.4375 && u["var"]==268.75 && u["rto"]==1298.4375,"RTT weights")
    old=u["rto"]
    check(!rto_sample(u,-1,500,60000,0) && u["rto"]==old,"negative RTT cannot mutate state")
    check(!rto_sample(u,100,0,60000,0) && !rto_sample(u,100,1000,500,0) && !rto_sample(u,100,500,60000,-1),"invalid bounds")
    check(rto_sample(big,100000,500,60000,0) && big["rto"]==60000,"timeout ceiling")
    check(rto_sample(zero,0,500,60000,0) && zero["var"]==0 && zero["rto"]==500,"zero clock granularity")
    check(rto_sample(tick,0,1000,60000,1) && tick["var"]==1 && tick["rto"]==1000,"one-tick granularity")
    print "PASS: shared RTT weights, distinct uTP/SCTP floors, ceiling, granularity, invalid samples"
}
AWK
