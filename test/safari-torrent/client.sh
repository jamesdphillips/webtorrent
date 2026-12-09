cat <<'JS'
window.WT={authorized:false,seedReady:false,sessions:[],error:null};
WT.summary=()=>({userAgent:navigator.userAgent,secure:isSecureContext,authorized:WT.authorized,seedReady:WT.seedReady,hash:WT.hashHex,metadataBytes:WT.info?.length,error:WT.error,sessions:WT.sessions.map(s=>({phase:s.phase,ice:s.pc.iceConnectionState,connection:s.pc.connectionState,sctp:s.pc.sctp?.state,answerReady:!!s.answer,opened:s.opened,closed:s.closed,header:s.header,metadataParts:s.metaParts,blocks:s.blocks,haves:s.haves,served:s.served,buffered:s.dc?.bufferedAmount,error:s.error}))});
WT.render=()=>document.getElementById('status').textContent=JSON.stringify(WT.summary(),null,2);
WT.authorizeLocal=()=>{WT.authorized=true;WT.render();};
WT.accept=async(phase,selected)=>{
 if(!WT.authorized||!WT.seedReady||![1,2].includes(phase))throw Error('Approval, seed readiness and valid phase required');
 if(WT.sessions.length!==phase-1)throw Error('Accept each phase once, in order');
 if(!BT.same(BT.text(selected.info_hash),WT.hash)||BT.text(selected.peer_id).length!==20||selected.offers?.length!==1||selected.offers[0].offer.type!=='offer')throw Error('Tracker identity/offer mismatch');
 const s={phase,peer:BT.text(selected.peer_id),opened:false,closed:false,error:null};WT.sessions.push(s);
 s.pc=new RTCPeerConnection({iceServers:[],iceCandidatePoolSize:0});
 s.pc.ondatachannel=e=>{try{BT.attach(s,e.channel);}catch(e){s.error=String(e);WT.render();}};
 s.pc.onconnectionstatechange=s.pc.oniceconnectionstatechange=()=>WT.render();
 await s.pc.setRemoteDescription(selected.offers[0].offer);
 await s.pc.setLocalDescription(await s.pc.createAnswer());
 await new Promise((resolve,reject)=>{if(s.pc.iceGatheringState==='complete'){resolve();return;}const timer=setTimeout(()=>reject(Error('ICE gathering timeout')),25000);s.pc.onicegatheringstatechange=()=>{if(s.pc.iceGatheringState==='complete'){clearTimeout(timer);resolve();}};});
 s.answer={action:'announce',info_hash:selected.info_hash,peer_id:WT.seedPeer,to_peer_id:selected.peer_id,offer_id:selected.offers[0].offer_id,answer:{type:'answer',sdp:s.pc.localDescription.sdp}};
 WT.render();return {phase,answerReady:true};
};
WT.answer=phase=>WT.sessions[phase-1].answer;
WT.stats=async phase=>{const s=WT.sessions[phase-1],stats=await s.pc.getStats(),out=[];stats.forEach(p=>{if(p.type==='candidate-pair'&&p.state==='succeeded')out.push({nominated:p.nominated,localAddress:stats.get(p.localCandidateId)?.address,localPort:stats.get(p.localCandidateId)?.port,remoteAddress:stats.get(p.remoteCandidateId)?.address,remotePort:stats.get(p.remoteCandidateId)?.port,bytesSent:p.bytesSent,bytesReceived:p.bytesReceived});});return out;};
WT.finish=phase=>{const s=WT.sessions[phase-1];if(!s.closed)throw Error('Wait for native channel close');s.pc.close();WT.render();};
WT.render();
JS
