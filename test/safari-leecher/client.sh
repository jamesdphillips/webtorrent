cat <<'JS'
window.WT={authorized:false,error:null,session:null};
WT.summary=()=>{const s=WT.session;return {userAgent:navigator.userAgent,secure:isSecureContext,authorized:WT.authorized,error:WT.error,...(s?{hash:s.hashHex,ice:s.pc.iceConnectionState,connection:s.pc.connectionState,sctp:s.pc.sctp?.state,offerReady:!!s.offer,opened:s.opened,closed:s.closed,header:s.header,metadataParts:s.metaParts,metadataBytes:s.info?.length,metadataVerified:s.metadataVerified,blocks:s.blocks,pieces:s.pieces,received:s.received,payloadVerified:s.payloadVerified,closeRequested:s.closeRequested,buffered:s.dc.bufferedAmount,error:s.error}:{})};};
WT.render=()=>document.getElementById('status').textContent=JSON.stringify(WT.summary(),null,2);
WT.authorizeLocal=()=>{WT.authorized=true;WT.render();};
WT.start=async magnet=>{
 if(!WT.authorized||WT.session)throw Error('Local approval and fresh page required');
 const m=/^magnet:\?xt=urn:btih:([0-9a-f]{40})$/.exec(magnet);if(!m)throw Error('One v1 hash-only magnet required');
 const s={hashHex:m[1],hash:Uint8Array.from(m[1].match(/../g),x=>parseInt(x,16)),peer:'-SL0001-123456789012',offerId:'safari-leecher-00001',opened:false,closed:false,error:null};WT.session=s;
 s.pc=new RTCPeerConnection({iceServers:[],iceCandidatePoolSize:0});
 const dc=s.pc.createDataChannel('webtorrent',{ordered:true});BT.attach(s,dc);
 s.pc.onconnectionstatechange=s.pc.oniceconnectionstatechange=()=>WT.render();
 await s.pc.setLocalDescription(await s.pc.createOffer());
 await new Promise((resolve,reject)=>{if(s.pc.iceGatheringState==='complete'){resolve();return;}const timer=setTimeout(()=>reject(Error('ICE gathering timeout')),25000);s.pc.onicegatheringstatechange=()=>{if(s.pc.iceGatheringState==='complete'){clearTimeout(timer);resolve();}};});
 s.offer={action:'announce',info_hash:String.fromCharCode(...s.hash),peer_id:s.peer,offer_id:s.offerId,offer:{type:'offer',sdp:s.pc.localDescription.sdp}};WT.render();return {offerReady:true};
};
WT.offer=()=>WT.session.offer;
WT.accept=async answer=>{const s=WT.session;if(!s?.offer||s.answer)throw Error('Offer required, one answer');if(answer.answer?.type!=='answer'||answer.offer_id!==s.offerId||answer.to_peer_id!==s.peer||!BT.same(BT.text(answer.info_hash),s.hash)||BT.text(answer.peer_id).length!==20)throw Error('Tracker answer identity');s.remote=BT.text(answer.peer_id);s.answer=true;await s.pc.setRemoteDescription(answer.answer);WT.render();};
WT.finish=()=>{const s=WT.session;if(!s.closed||!s.payloadVerified)throw Error('Wait for verified transfer and real channel close');s.pc.close();WT.render();};
WT.stats=async()=>{const s=WT.session,stats=await s.pc.getStats(),out=[];stats.forEach(p=>{if(p.type==='candidate-pair'&&p.state==='succeeded')out.push({nominated:p.nominated,localAddress:stats.get(p.localCandidateId)?.address,localPort:stats.get(p.localCandidateId)?.port,remoteAddress:stats.get(p.remoteCandidateId)?.address,remotePort:stats.get(p.remoteCandidateId)?.port,bytesSent:p.bytesSent,bytesReceived:p.bytesReceived});});return out;};
WT.render();
JS
