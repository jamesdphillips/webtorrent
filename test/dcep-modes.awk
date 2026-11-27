function check(ok,why){checks++;if(!ok){print "FAIL: DCEP mode "why>"/dev/stderr";exit 1}}
BEGIN{
    split("0 1 2 128 129 130",types)
    split("3 0 1 0 0 0 0 7 0 2 0 1 206 187 120",b)
    for(i=1;i<=6;i++){
        b[2]=types[i]
        check(dcep_open(b,15,0,1,f,1),"all six standard modes")
        check(f["priority"]==256&&f["unordered"]==(types[i]>=128)&&f["policy"]==types[i]%128,"priority, ordering and policy")
        check(f["reliability"]==(types[i]%128?7:0),"policy parameter and reliable ignore")
        check(length(f["label"])==2&&f["protocol"]=="x","UTF-8 label and protocol")
        check(!dcep_open(b,15,1,1,f,1)&&!("label" in f),"parity rejection clears fields")
    }
    split("3 127 131 255",bad)
    for(i=1;i<=4;i++){
        b[2]=bad[i];check(!dcep_open(b,15,0,1,f,1),"reserved channel types")
    }
    b[2]=0;check(dcep_open(b,15,0,1,f)&&!("policy" in f)&&!("unordered" in f)&&!("reliability" in f),"legacy fields stay unchanged")
    b[2]=128;check(!dcep_open(b,15,0,1,f)&&!("label" in f),"legacy unordered rejection stays unchanged")
    print "PASS: all DCEP OPEN modes, policy parameters, parity, UTF-8 and legacy fields ("checks" checks)"
}
