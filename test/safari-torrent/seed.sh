cat <<'JS'
BT.attach=(s,dc)=>{
 if(s.dc)throw Error('Unexpected second data channel');
 s.dc=dc;dc.binaryType='arraybuffer';s.pending=new Uint8Array();s.header=false;s.remoteMeta=0;s.metaParts=[];s.blocks=[];s.haves=[];s.served=0;
 const fail=e=>{s.error=String(e);WT.render();};
 const message=b=>{
  const id=b[0];
  if(id===20){
   if(b.length<3)throw Error('Short extension');
   if(b[1]!==0&&b[1]!==1)return;
   const q=BT.decode(b.subarray(2));
   if(b[1]===0){if(q.value.m&&'ut_metadata'in q.value.m)s.remoteMeta=q.value.m.ut_metadata;return;}
   if(b[1]!==1||q.value.msg_type!==0)return;
   const part=q.value.piece;
   if(!s.remoteMeta||!Number.isInteger(part)||part<0||part*16384>=WT.info.length)throw Error('Invalid metadata request');
   const data=WT.info.subarray(part*16384,Math.min((part+1)*16384,WT.info.length));
   BT.send(s,20,BT.join(Uint8Array.of(s.remoteMeta),BT.encode({msg_type:1,piece:part,total_size:WT.info.length}),data));
   if(!s.metaParts.includes(part))s.metaParts.push(part);WT.render();return;
  }
  if(id===2){if(b.length!==1)throw Error('Bad interested');BT.send(s,1);return;}
  if(id===6){
   if(b.length!==13)throw Error('Bad piece request');
   const piece=BT.number(b,1),offset=BT.number(b,5),size=BT.number(b,9),at=piece*32768+offset;
   if(piece>1||!size||size>16384||at+size>Math.min(40000,(piece+1)*32768))throw Error('Piece bounds');
   BT.send(s,7,BT.join(BT.u32(piece),BT.u32(offset),WT.payload.subarray(at,at+size)));
   const key=piece+':'+offset+':'+size;if(!s.blocks.includes(key)){s.blocks.push(key);s.served+=size;}WT.render();return;
  }
  if(id===4){if(b.length!==5||BT.number(b,1)>1)throw Error('Bad HAVE');const piece=BT.number(b,1);if(!s.haves.includes(piece))s.haves.push(piece);WT.render();}
 };
 dc.onopen=()=>{s.opened=true;WT.render();};if(dc.readyState==='open')s.opened=true;
 dc.onmessage=e=>{try{
  if(!(e.data instanceof ArrayBuffer))throw Error('Expected binary stream');
  s.pending=BT.join(s.pending,new Uint8Array(e.data));if(s.pending.length>1048576)throw Error('Stream bound');
  if(!s.header){if(s.pending.length<68)return;const h=s.pending.subarray(0,68);if(!BT.same(h.subarray(0,20),BT.text('\x13BitTorrent protocol'))||!(h[25]&16)||!BT.same(h.subarray(28,48),WT.hash)||!BT.same(h.subarray(48,68),s.peer))throw Error('Handshake identity');s.header=true;s.pending=s.pending.slice(68);const reply=new Uint8Array(68);reply.set(BT.text('\x13BitTorrent protocol'));reply[25]=16;reply.set(WT.hash,28);reply.set(BT.text(WT.seedPeer),48);dc.send(reply);BT.send(s,5,Uint8Array.of(192));BT.send(s,20,BT.join(Uint8Array.of(0),BT.encode({m:{ut_metadata:1},metadata_size:WT.info.length})));}
  while(s.pending.length>=4){const n=BT.number(s.pending);if(n>1048576)throw Error('Frame bound');if(s.pending.length<n+4)break;const b=s.pending.slice(4,n+4);s.pending=s.pending.slice(n+4);if(n)message(b);}
 }catch(e){fail(e);}};
 dc.onclose=()=>{s.closed=true;s.buffered=dc.bufferedAmount;if(s.pending.length)fail('Partial stream at close');WT.render();};
 dc.onerror=e=>fail(e.error?.message||'Data channel error');
};
JS
