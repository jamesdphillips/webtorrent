function unknown(kind,prefix,    p,q,h,n,m,i,b){
 m=sctp_frame(q,5001,5000,101,kind,400);q[14]=90
 for(i=17;i<=m;i++)q[i]=i%256
 quoted=bytes_hex(q,13,16)
 if(prefix){b[1]=43;n=sctp_user_packet(p,5001,5000,101,101,1,1,53,b,1,3,association["idata"])}
 else{n=12;for(i=1;i<=12;i++)p[i]=q[i]}
 for(i=13;i<=m;i++)p[++n]=q[i]
 m=sctp_heartbeat(h,5001,5000,101,now,11,32)
 for(i=13;i<=m;i++)p[++n]=h[i]
 sctp_checksum(p,n);deliver(p,n)
}
BEGIN{
 for(mode=0;mode<=1;mode++){
 array_clear(pmtu);rx_ready=0;init(mode)
 before=emitted;unknown(223,0)
 check(emitted==before+2&&app_hex(out_hex[before+1],error)==420&&be_get(error,19,2)==404,"default error quote stays complete when it fits")
 check(channel_pmtu_path(1,36,1200,4096),"smallest DATA path budget")
 for(j=0;j<4;j++){
  before=emitted;kind=63+64*j;unknown(kind,0)
  check(emitted-before==j%2+(j>=2),"unknown chunk stop/skip and report action bits")
  if(j%2){
   check(out_type[before+1]==9&&app_hex(out_hex[before+1],error)==36,"error fits budget")
   check(be_get(error,17,2)==6&&be_get(error,19,2)==20&&be_get(error,15,2)==24,"bounded outer lengths")
   check(bytes_hex(error,21,16)==quoted&&be_get(error,23,2)==400,"original chunk header and quoted prefix preserved")
  }
  if(j>=2)check(out_type[emitted]==5,"skip continues to following heartbeat")
 }
 n=sctp_frame(p,5001,5000,101,223,5);p[14]=90;p[17]=77;sctp_checksum(p,n)
 before=emitted;deliver(p,n)
 check(emitted==before+1&&app_hex(out_hex[emitted],error)==28,"odd quote has aligned outer packet")
 check(be_get(error,15,2)==13&&be_get(error,19,2)==9&&be_get(error,23,2)==5&&error[25]==77,"odd quote lengths exclude padding")
 check(!error[26]&&!error[27]&&!error[28],"quote padding is zero")
 reset["ready"]=0;before=emitted;unknown(130,0)
 check(emitted==before+1&&out_type[emitted]==5,"unnegotiated RE-CONFIG follows skip-without-report action")
 reset["ready"]=1
 before=emitted;unknown(132,0)
 check(emitted==before+1&&out_type[emitted]==5,"PAD remains recognized and silently skipped")
 before=emitted;unknown(127,1)
 check(emitted==before+2&&out_type[before+1]==9&&out_type[emitted]==3,"stop reports error and still acknowledges preceding DATA")
 check(app_hex(out_hex[emitted],sack)<=36&&be_get(sack,25,2)==1,"preceding DATA uses bounded SACK")
 n=sctp_frame(p,5001,5000,101,4,400);be_put(p,17,1,2);be_put(p,19,396,2)
 for(i=21;i<=n;i++)p[i]=i%256
 sctp_checksum(p,n);before=emitted;deliver(p,n)
 check(emitted==before+1&&app_hex(out_hex[emitted],reply)==412&&reply[13]==5,"large heartbeat response keeps required information")
 check(bytes_hex(reply,17,396)==bytes_hex(p,17,396),"heartbeat information not truncated")
 n=sctp_frame(p,5001,5000,101,130,404);be_put(p,17,16384,2);be_put(p,19,400,2)
 for(i=21;i<=n;i++)p[i]=i%256
 sctp_checksum(p,n);before=emitted;deliver(p,n)
 check(emitted==before+1&&app_hex(out_hex[emitted],error)==420&&be_get(error,17,2)==8,"unrecognized parameter report keeps its full value")
 check(bytes_hex(error,21,400)==bytes_hex(p,17,400),"parameter quote remains complete")
 }
 print "PASS: production bounded chunk errors, action bits, prior DATA acknowledgment and required opaque echoes ("checks" checks)"
}
