function fail() { print "bad tracker request" > "/dev/stderr"; exit 1 }
function u32(value,    i,byte) {
    for(i=3;i>=0;i--) {byte[i]=value%256;value=int(value/256)}
    for(i=0;i<4;i++) printf "%c",byte[i]
}
{for(i=1;i<=NF;i++) bytes[++n]=$i}
END {
    action=0; for(i=9;i<=12;i++) action=action*256+bytes[i]
    if(action==0) {
        if(size!=16) fail()
        split("0 0 4 23 39 16 25 128",magic," ")
        for(i=1;i<=8;i++) if(bytes[i]!=magic[i]) fail()
        u32(0)
        for(i=13;i<=16;i++) {
            value=bytes[i]
            if(i==13 && poison=="wrong-transaction") value+=(value%2 ? -1 : 1)
            printf "%c",value
        }
        printf "%c%c%c%c%c%c%c%c",(poison!="" ? 9 : 1),2,3,4,128,255,0,9
        print "connect" > log_file
        exit
    }
    if(action!=1 || size<98) fail()
    split("1 2 3 4 128 255 0 9",cookie," ")
    for(i=1;i<=8;i++) if(bytes[i]!=cookie[i]) fail()
    for(i=1;i<=20;i++) if(bytes[16+i]!=bytes[size+i]) fail()
    event=0;left=0;uploaded=0;key=""
    for(i=81;i<=84;i++) event=event*256+bytes[i]
    for(i=65;i<=72;i++) left=left*256+bytes[i]
    for(i=73;i<=80;i++) uploaded=uploaded*256+bytes[i]
    for(i=89;i<=92;i++) key=key sprintf("%02x",bytes[i])
    data=""
    for(i=99;i<=size;) {
        kind=bytes[i++];if(kind==0)break;if(kind==1)continue
        len=bytes[i++];if(i+len-1>size)fail()
        for(j=0;j<len;j++) if(kind==2) data=data sprintf("%c",bytes[i+j])
        i+=len
    }
    if(data!="/announce?auth=a%2Fb") fail()
    print "announce",event,bytes[97]*256+bytes[98],left,uploaded,key,data,family > log_file
    u32(1); for(i=13;i<=16;i++) printf "%c",bytes[i]
    u32(60);u32(1);u32(1)
    if(family==2) printf "%c%c%c%c",127,0,0,1
    else {for(i=0;i<15;i++)printf "%c",0;printf "%c",1}
    printf "%c%c",int(port/256),port%256
}
