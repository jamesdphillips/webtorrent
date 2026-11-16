function check(ok,why) {
    if (!ok) { print "FAIL: " why > "/dev/stderr"; exit 1 }
}
BEGIN {
    split("3 0 1 0 0 0 0 0 0 5 0 0 112 114 111 98 101",b)
    check(dcep_open(b,17,1,0,f) && f["label"]=="probe" && f["priority"]==256,"reliable ordered OPEN")
    check(!dcep_open(b,17,2,0,f),"server cannot open even stream")
    check(dcep_open(b,17,2,1,f),"client can open even stream")
    check(!dcep_open(b,17,65535,0,f),"reserved stream")
    check(!dcep_open(b,16,1,0,f),"truncated label")
    check(!dcep_open(b,18,1,0,f),"extra byte")
    b[8]=255
    check(dcep_open(b,17,1,0,f),"ignore reliable-channel reliability parameter")
    b[2]=128
    check(!dcep_open(b,17,1,0,f),"unsupported unordered type")
    b[2]=0; b[13]=128
    check(!dcep_open(b,17,1,0,f),"bad label UTF-8")
    b[13]=112; b[9]=255
    check(!dcep_open(b,17,1,0,f),"label length overrun")
    b[9]=0; b[12]=1
    check(!dcep_open(b,17,1,0,f),"protocol length overrun")
    for (i=1; i<=12; i++) b[i]=0
    b[1]=3
    check(dcep_open(b,12,1,0,f) && f["label"]=="" && f["protocol"]=="","empty label and protocol")
    split("0 127 194 128 223 191 224 160 128 237 159 191 240 144 128 128 244 143 191 191",u)
    check(utf8_valid(u,1,20),"UTF-8 scalar boundaries")
    split("237 160 128",u); check(!utf8_valid(u,1,3),"surrogate")
    split("224 159 191",u); check(!utf8_valid(u,1,3),"overlong form")
    split("244 144 128 128",u); check(!utf8_valid(u,1,4),"above Unicode limit")
    split("194",u); check(!utf8_valid(u,1,1),"short multibyte form")
    split("192 128",u); check(!utf8_valid(u,1,2),"overlong NUL")
    check(!utf8_valid(u,1,-1) && !utf8_valid(u,1,1.5),"invalid UTF-8 slice")
}
