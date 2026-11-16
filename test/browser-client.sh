# Emit client-side test code for Safari evaluation; no server JS runtime.
reply_bytes=${BROWSER_REPLY_BYTES:-4}
case $reply_bytes in ''|*[!0-9]*) exit 1 ;; esac
[ "$reply_bytes" -ge 1 ] && [ "$reply_bytes" -le 65536 ] || exit 1
printf 'window.wtProbe={events:[],candidates:[],messages:[],replyBytes:%s};\n' "$reply_bytes"
cat <<'JS'
wtProbe.pc=new RTCPeerConnection({iceServers:[]});
wtProbe.dc=wtProbe.pc.createDataChannel('probe');
wtProbe.dc.binaryType='arraybuffer';
wtProbe.dc.onopen=()=>wtProbe.events.push('dc:open');
wtProbe.dc.onmessage=e=>{
    wtProbe.messages.push(Array.from(new Uint8Array(e.data)));
    const reply=new Uint8Array(wtProbe.replyBytes);
    if(reply.length===4) reply.set([255,0,13,10]);
    else for(let i=0;i<reply.length;i++) reply[i]=i%256;
    wtProbe.dc.send(reply);
};
wtProbe.pc.onicecandidate=e=>{if(e.candidate)wtProbe.candidates.push(e.candidate.toJSON());};
wtProbe.pc.oniceconnectionstatechange=()=>wtProbe.events.push('ice:'+wtProbe.pc.iceConnectionState);
wtProbe.pc.onconnectionstatechange=()=>wtProbe.events.push('pc:'+wtProbe.pc.connectionState);
wtProbe.pc.createOffer().then(x=>wtProbe.pc.setLocalDescription(x)).then(()=>wtProbe.ready=true).catch(e=>wtProbe.error=String(e));
JS
