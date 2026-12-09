cat <<'CLIENT'
window.WT={authorized:false,started:false,events:[],generations:[],error:null,case:null,pc:null,dc:null};
WT.snapshot=()=>({authorized:WT.authorized,started:WT.started,case:WT.case,userAgent:navigator.userAgent,secure:isSecureContext,ice:WT.pc?.iceConnectionState,connection:WT.pc?.connectionState,signaling:WT.pc?.signalingState,sctp:WT.pc?.sctp?.state,generations:WT.generations,events:WT.events,error:WT.error});
WT.render=()=>document.getElementById('status').textContent=JSON.stringify(WT.snapshot(),null,2);
WT.event=s=>{WT.events.push(s);WT.render();};
WT.authorizeLocal=()=>{WT.authorized=true;document.getElementById('start').disabled=WT.started;WT.render();};
WT.makeChannel=g=>{
 const record={generation:g,stream:1,ordered:g===1,opened:false,closed:false,received:0,verified:false,sent:0,buffered:0};WT.generations.push(record);
 const dc=WT.pc.createDataChannel('reset-'+g,{id:1,ordered:g===1});WT.dc=dc;dc.binaryType='arraybuffer';
 dc.onopen=()=>{record.opened=true;const b=new Uint8Array(16384);for(let i=0;i<b.length;i++)b[i]=(i+g*17)%256;dc.send(b);record.sent=b.length;record.buffered=dc.bufferedAmount;WT.event('open:'+g);};
 dc.onmessage=e=>{const b=new Uint8Array(e.data);record.received++;record.verified=b.length===16384&&b.every((value,i)=>value===((255-i+g*31)%256+256)%256);record.buffered=dc.bufferedAmount;if(!record.verified)WT.error='payload mismatch generation '+g;WT.event('message:'+g);};
 dc.onclose=()=>{record.closed=true;record.buffered=dc.bufferedAmount;WT.event('close:'+g);};
 dc.onerror=e=>{WT.error='data channel '+g+': '+(e.error?.message||'error');WT.render();};
};
WT.start=async name=>{
 if(!WT.authorized)throw Error('Local WebRTC/mDNS approval required');
 if(WT.started||!['v4-dash','v6-system'].includes(name))throw Error('Fresh page and valid case required');
 document.getElementById('start').disabled=true;WT.started=true;WT.case=name;WT.pc=new RTCPeerConnection({iceServers:[],iceCandidatePoolSize:0});
 WT.pc.oniceconnectionstatechange=()=>WT.event('ice:'+WT.pc.iceConnectionState);
 WT.pc.onconnectionstatechange=()=>WT.event('pc:'+WT.pc.connectionState);
 WT.makeChannel(1);await WT.pc.setLocalDescription(await WT.pc.createOffer());
 await new Promise((resolve,reject)=>{if(WT.pc.iceGatheringState==='complete'){resolve();return;}const timer=setTimeout(()=>reject(Error('ICE gathering timeout')),30000);WT.pc.onicegatheringstatechange=()=>{if(WT.pc.iceGatheringState==='complete'){clearTimeout(timer);resolve();}};});
 WT.offer=WT.pc.localDescription.sdp;WT.event('offer-ready');return {case:name,offerReady:true};
};
WT.answer=async sdp=>{await WT.pc.setRemoteDescription({type:'answer',sdp:sdp.replace(/\r?\n/g,'\r\n')});WT.event('answer-applied');};
WT.closeChannel=()=>{if(!WT.dc||WT.dc.readyState!=='open')throw Error('Channel not open');WT.dc.close();WT.event('browser-close:'+WT.generations.length);};
WT.reuse=()=>{if(WT.generations.length!==1||WT.dc.readyState!=='closed')throw Error('Wait for first reset');WT.makeChannel(2);WT.event('reuse:1');};
WT.finish=()=>{if(WT.dc?.readyState!=='closed')throw Error('Close both channels first');WT.pc.close();WT.event('pc-closed');};
WT.stats=async()=>{const stats=await WT.pc.getStats();const result=[];stats.forEach(s=>{if(s.type==='candidate-pair'&&s.state==='succeeded')result.push({id:s.id,nominated:s.nominated,local:stats.get(s.localCandidateId)?.address,remote:stats.get(s.remoteCandidateId)?.address,localPort:stats.get(s.localCandidateId)?.port,remotePort:stats.get(s.remoteCandidateId)?.port,bytesSent:s.bytesSent,bytesReceived:s.bytesReceived});});return result;};
document.getElementById('start').onclick=()=>WT.start(document.getElementById('case').value).catch(e=>{WT.error=String(e);WT.render();});WT.render();
CLIENT
