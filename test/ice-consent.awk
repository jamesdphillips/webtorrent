function check(ok,label){tests++;if(!ok){print "FAIL: " label>"/dev/stderr";exit 1}}
function begin(at){return ice_consent_begin(s,t,base,peer,at,at,4000,++generation)}
BEGIN{
    base="4:7f000001:4000:0";peer="4:7f000001:4001:0";other="4:7f000001:4002:0"
    a="000000000000000000000001";b="000000000000000000000002"
    check(begin(0),"begin with confirmed path")
    check(!ice_consent_due(s,t,3999),"minimum pacing")
    check(ice_consent_send(s,t,4000,a,6000),"first one-shot check")
    check(!ice_consent_send(s,t,4000,b,4000),"no retransmission")
    check(!ice_consent_reply(s,t,4100,a,other,base,0),"foreign source ignored")
    check(!ice_consent_reply(s,t,4100,a,peer,other,0),"foreign receiving base ignored")
    check(ice_consent_reply(s,t,4200,a,peer,base,0),"authenticated success")
    check(s["expires"]==34200&&t["n"]==0,"success renews and consumes transaction")
    check(!ice_consent_reply(s,t,4300,a,peer,base,0)&&s["expires"]==34200,"replay cannot renew")
    check(!ice_consent_send(s,t,10000,a,4000),"recent nonce reuse refused")
    check(ice_consent_send(s,t,10000,b,4000),"new nonce")
    check(!ice_consent_reply(s,t,11000,b,peer,base,500)&&s["expires"]==34200,"error cannot renew")
    check(!ice_consent_ready(s,t,10999),"clock rollback ignored")
    check(ice_consent_ready(s,t,34199),"last permitted millisecond")
    check(!ice_consent_ready(s,t,34200)&&s["state"]=="expired","exact expiry")
    check(!ice_consent_reply(s,t,34201,b,peer,base,0),"late success cannot revive")
    check(!ice_consent_begin(s,t,base,peer,34201,34201,4000,generation),"same generation cannot revive")
    check(begin(40000),"new generation")
    check(ice_consent_send(s,t,44000,a,4000),"revocation transaction")
    check(ice_consent_reply(s,t,44001,a,peer,base,403)==-1&&s["state"]=="revoked","authenticated 403 revokes")
    check(!ice_consent_due(s,t,48000),"no probes after revocation")
    check(begin(50000),"fresh session")
    check(ice_consent_send(s,t,54000,a,4000),"lost check")
    check(ice_consent_send(s,t,58000,b,4000),"new check without retry")
    check(ice_consent_reply(s,t,58100,a,peer,base,0),"older outstanding response accepted")
    check(ice_consent_reply(s,t,58200,b,peer,base,0),"newer response accepted")
    check(begin(100000),"fresh timeout session")
    check(ice_consent_send(s,t,104000,a,4000),"transaction starts")
    check(ice_consent_ready(s,t,112000)&&t["n"]==0,"RTT-based transaction timeout")
    check(!ice_consent_reply(s,t,112001,a,peer,base,0),"timed-out response ignored")
    check(!ice_consent_begin(s,t,base,peer,0,30000,4000,generation+1),"stale initial validation")
    check(!ice_consent_begin(s,t,base,peer,0,0,3999,generation+1),"too-fast interval")
    check(!ice_consent_begin(s,t,base,peer,0,0,6001,generation+1),"too-slow default jitter")
    check(!ice_consent_begin(s,t,base,peer,1,0,5000,generation+1),"future validation")
    check(!ice_consent_begin(s,t,base,peer,0,9007199254710992,5000,generation+1),"unsafe clock")
    v6="6:00000000000000000000000000000001:4001:0"
    check(!ice_consent_begin(s,t,base,v6,0,0,5000,generation+1),"incompatible family")
    check(!ice_consent_begin(s,t,base,peer,0,0,5000,9007199254740992),"unsafe generation")
    check(begin(200000),"bounded outstanding session")
    for(i=1;i<=7;i++){
        nonce=sprintf("%024x",i);now=200000+4000*i
        s["rto"]=60000
        check(ice_consent_send(s,t,now,nonce,4000),"bounded pending check " i)
        check(t["n"]==i,"pending count " i)
    }
    check(!ice_consent_ready(s,t,230000)&&!("n" in t),"expiry drops every outstanding transaction")
    print "PASS: consent pacing, one-shot transactions, endpoint binding, renewal, replay, revocation and expiry (" tests " checks)"
}
