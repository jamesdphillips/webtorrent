function check(ok,label){checks++;if(!ok){print "FAIL: I-FORWARD "label>"/dev/stderr";exit 1}}
function hex(a,at,n,    i,s){for(i=at;i<at+n;i++)s=s sprintf("%02x",a[i]);return s}
BEGIN{
    check(!sctp_iforward(p,5000,5001,101,0,missing,1),"missing entry fields")
    entries[1,"sid"]=2;entries[1,"unordered"]=0;entries[1,"mid"]=4294967295
    entries[2,"sid"]=65534;entries[2,"unordered"]=1;entries[2,"mid"]=1
    n=sctp_iforward(p,5000,5001,101,4294967295,entries,2)
    check(n==36&&sctp_valid(p,n,101),"wire CRC")
    check(hex(p,13,24)=="c2000018ffffffff00020000fffffffffffe000100000001","independent entries vector")
    check(sctp_iforward_fields(p,n,13,f)&&f["count"]==2&&f["cum"]==4294967295&&f[1,"sid"]==2&&!f[1,"unordered"]&&f[1,"mid"]==4294967295&&f[2,"sid"]==65534&&f[2,"unordered"]&&f[2,"mid"]==1,"32-bit ordered/unordered identities")
    p[14]=255;be_put(p,23,65534,2);be_put(p,31,65535,2);sctp_checksum(p,n)
    check(sctp_valid(p,n,101)&&sctp_iforward_fields(p,n,13,f)&&!f[1,"unordered"]&&f[2,"unordered"],"reserved flags/entry bits ignored")
    n=sctp_iforward(p,5000,5001,101,0,entries,0)
    check(n==20&&sctp_valid(p,n,101)&&sctp_iforward_fields(p,n,13,f)&&!f["count"]&&!( (1 SUBSEP "mid") in f),"empty entries clear old fields")
    for(i=1;i<=509;i++){entries[i,"sid"]=i;entries[i,"unordered"]=i%2;entries[i,"mid"]=4294967295-i}
    n=sctp_iforward(p,5000,5001,101,0,entries,509)
    check(n==4092&&sctp_valid(p,n,101)&&sctp_iforward_fields(p,n,13,f)&&f["count"]==509&&f[509,"mid"]==4294966786,"maximum packet")
    check(!sctp_iforward(p,5000,5001,101,0,entries,510)&&!sctp_iforward(p,5000,5001,101,0,entries,-1),"entry count bounds")
    entries[1,"unordered"]=2;check(!sctp_iforward(p,5000,5001,101,0,entries,1),"sender reserved bits");entries[1,"unordered"]=0
    entries[1,"mid"]=4294967296;check(!sctp_iforward(p,5000,5001,101,0,entries,1),"MID bounds");entries[1,"mid"]=0
    check(!sctp_iforward(p,5000,5001,101,-1,entries,1),"cumulative TSN bounds")
    n=sctp_iforward(p,5000,5001,101,0,entries,1)
    for(len=7;len<=17;len++)if(len!=8&&len!=16){be_put(p,15,len,2);check(!sctp_iforward_fields(p,n,13,f),"invalid entry stride")}
    be_put(p,15,24,2);check(!sctp_iforward_fields(p,n,13,f),"truncated entry")
    be_put(p,15,16,2);p[13]=192;check(!sctp_iforward_fields(p,n,13,f)&&!("cum" in f),"old FORWARD type is distinct")
    print "PASS: I-FORWARD vectors, 32-bit ordered/unordered entries, reserved bits and malformed bounds ("checks" checks)"
}
