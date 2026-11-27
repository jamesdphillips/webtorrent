# Independently inspect encrypted datagrams emitted through the native carrier.
{for(i=1;i<=NF;i++)b[++count]=$i}
END{
    split("32 512 1024 4096",plain," ")
    cursor=1
    while(cursor<=count){
        if(cursor+3>count)exit 1
        size=0;scale=1
        for(i=0;i<4;i++){size+=b[cursor+i]*scale;scale*=256}
        start=cursor+4;end=start+size
        if(!size||end>count+1)exit 1
        array_clear(packet);for(i=start;i<end;i++)packet[i-start+1]=b[i]
        ordinal=dtls_wire_track(state,packet,size);if(ordinal<0)exit 1
        packet_app=0
        for(pos=start;pos<end;pos+=record){
            if(pos+12>=end)exit 1
            record=13+be_get(b,pos+11,2)
            if(pos+record>end)exit 1
            if(b[pos]==23){
                if(pos!=start||record!=size||++application>4||size!=plain[application]+37)exit 1
                if(ordinal!=application)exit 1
                packet_app=1
                printf "PASS: plaintext %s bytes, encrypted UDP payload %s bytes\n",plain[application],size
            }
        }
        if(!packet_app&&ordinal)exit 1
        cursor=end
    }
    if(application!=4)exit 1
}
