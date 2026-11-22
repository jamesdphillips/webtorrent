function check(ok,label){checks++;if(!ok){print "FAIL: I-DATA "label>"/dev/stderr";exit 1}}
function hex(a,at,n,    i,s){for(i=at;i<at+n;i++)s=s sprintf("%02x",a[i]);return s}
BEGIN{
    d[1]=255;n=sctp_idata(p,5000,5001,101,4294967295,65535,4294967295,3,53,d,1)
    check(n==36&&sctp_valid(p,n,101),"packet shape and CRC")
    check(hex(p,1,8)=="1388138900000065"&&hex(p,13,24)=="40030015ffffffffffff0000ffffffff00000035ff000000","independent header/payload/padding vector")
    check(sctp_idata_fields(p,n,13,f)==1&&f["tsn"]==4294967295&&f["sid"]==65535&&f["mid"]==4294967295&&f["ppid"]==53&&f["fsn"]==0&&f["offset"]==33,"begin fields")
    for(flags=0;flags<16;flags++){
        n=sctp_idata(p,1,65535,4294967295,0,0,0,flags,4294967295,d,1)
        check(n==36&&sctp_valid(p,n,4294967295)&&sctp_idata_fields(p,n,13,f)==1,"all valid flags")
        begin=int(flags/2)%2
        check(f["begin"]==begin&&f["end"]==flags%2&&f["unordered"]==int(flags/4)%2&&f["immediate"]==int(flags/8),"flag interpretation")
        check(begin?f["ppid"]==4294967295&&f["fsn"]==0:!("ppid" in f)&&f["fsn"]==4294967295,"PPID versus FSN and stale-field removal")
    }
    p[14]=243;be_put(p,23,65535,2);sctp_checksum(p,n)
    check(sctp_valid(p,n,4294967295)&&sctp_idata_fields(p,n,13,f)==1&&f["begin"]&&f["end"]&&!f["unordered"]&&!f["immediate"],"reserved flags/word ignored")
    for(i=1;i<=4064;i++)d[i]=i%256
    n=sctp_idata(p,5000,5001,101,0,1,0,2,53,d,4064)
    check(n==4096&&sctp_valid(p,n,101)&&sctp_idata_fields(p,n,13,f)==4064&&p[4096]==224,"maximum framed payload")
    check(!sctp_idata(p,5000,5001,101,0,1,0,3,53,d,4065)&&!sctp_idata(p,5000,5001,101,0,1,0,3,53,d,0),"payload bounds")
    d[1]=256;check(!sctp_idata(p,5000,5001,101,0,1,0,3,53,d,1),"invalid byte")
    delete d[1];check(!sctp_idata(p,5000,5001,101,0,1,0,3,53,d,1),"missing byte");d[1]=1
    check(!sctp_idata(p,5000,5001,101,-1,1,0,3,53,d,1),"TSN bounds")
    check(!sctp_idata(p,5000,5001,101,0,65536,0,3,53,d,1),"stream bounds")
    check(!sctp_idata(p,5000,5001,101,0,1,4294967296,3,53,d,1),"MID bounds")
    check(!sctp_idata(p,5000,5001,101,0,1,0,16,53,d,1),"sender reserved flags")
    check(!sctp_idata(p,5000,5001,101,0,1,0,3,-1,d,1),"PPID/FSN bounds")
    n=sctp_idata(p,5000,5001,101,0,1,0,3,53,d,1)
    for(i=13;i<=36;i++)p[i+24]=p[i]
    be_put(p,49,7,4);sctp_checksum(p,60)
    check(sctp_valid(p,60,101)&&sctp_idata_fields(p,60,37,f)==1&&f["mid"]==7&&f["offset"]==57,"bundled chunk offset")
    p[37]=0;check(!sctp_idata_fields(p,60,37,f)&&!("mid" in f),"wrong chunk clears fields");p[37]=64
    be_put(p,39,20,2);check(!sctp_idata_fields(p,60,37,f),"empty DATA rejected")
    be_put(p,39,25,2);check(!sctp_idata_fields(p,60,37,f),"truncated payload")
    check(!sctp_idata_fields(p,60,37.5,f)&&!sctp_idata_fields(p,60,12,f),"chunk offset bounds")
    print "PASS: I-DATA vectors, flags, MID/FSN/PPID, payload bounds, bundling and malformed chunks ("checks" checks)"
}
