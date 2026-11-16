# Emit client-side test code for Safari evaluation; no server JS runtime.
cat <<'JS'
window.wtProbe={events:[],candidates:[],messages:[]};
wtProbe.pc=new RTCPeerConnection({iceServers:[]});
wtProbe.dc=wtProbe.pc.createDataChannel('probe',{negotiated:true,id:0});
wtProbe.dc.binaryType='arraybuffer';
wtProbe.dc.onopen=()=>wtProbe.events.push('dc:open');
wtProbe.dc.onmessage=e=>{
    wtProbe.messages.push(Array.from(new Uint8Array(e.data)));
    wtProbe.dc.send(new Uint8Array([255,0,13,10]));
};
wtProbe.pc.onicecandidate=e=>{if(e.candidate)wtProbe.candidates.push(e.candidate.toJSON());};
wtProbe.pc.oniceconnectionstatechange=()=>wtProbe.events.push('ice:'+wtProbe.pc.iceConnectionState);
wtProbe.pc.onconnectionstatechange=()=>wtProbe.events.push('pc:'+wtProbe.pc.connectionState);
wtProbe.pc.createOffer().then(x=>wtProbe.pc.setLocalDescription(x)).then(()=>wtProbe.ready=true).catch(e=>wtProbe.error=String(e));
JS
