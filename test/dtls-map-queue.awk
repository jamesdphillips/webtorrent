function check(ok,msg){if(!ok){print "FAIL: "msg >"/dev/stderr";exit 1}}
BEGIN{
 b[1]=9
 for(j=1;j<=64;j++)channel_emit(b,1)
 for(j=1;j<=64;j++){
  file=wire_queue "/"(j%64);check((getline line <file)==1&&line==j" 1","queue order");close(file)
 }
 channel_emit(b,1);file=wire_queue "/failed"
 check((getline line <file)==1&&line==1,"queue overflow disables mapping");close(file)
 channel_emit(b,1);check(emitted==66,"mapping failure does not stop ordinary output")
 print "PASS: production channel emitter bounds its plaintext queue at64 and continues after overflow"
 exit
}
