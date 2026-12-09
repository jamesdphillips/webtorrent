cat <<'JS'
BT.attach=(s,dc)=>{
 s.dc=dc;dc.binaryType='arraybuffer';s.pending=new Uint8Array();s.header=false;s.metaParts=[];s.blocks=[];s.pieces=[];s.received=0;s.queue=Promise.resolve();
 s.fail=e=>{s.error=String(e);WT.render();};
 dc.onopen=()=>{try{s.opened=true;const h=new Uint8Array(68);h.set(BT.text('\x13BitTorrent protocol'));h[25]=16;h.set(s.hash,28);h.set(BT.text(s.peer),48);dc.send(h);WT.render();}catch(e){s.fail(e);}};
 dc.onmessage=e=>{s.queue=s.queue.then(async()=>{
  if(s.error)return;if(!(e.data instanceof ArrayBuffer))throw Error('Binary data required');s.pending=BT.join(s.pending,new Uint8Array(e.data));if(s.pending.length>1048576)throw Error('Stream bound');
  if(!s.header){if(s.pending.length<68)return;const h=s.pending.subarray(0,68);if(!BT.same(h.subarray(0,20),BT.text('\x13BitTorrent protocol'))||!(h[25]&16)||!BT.same(h.subarray(28,48),s.hash)||!BT.same(h.subarray(48,68),s.remote))throw Error('Handshake identity');s.header=true;s.pending=s.pending.slice(68);BT.send(s,20,BT.join(Uint8Array.of(0),BT.encode({m:{ut_metadata:1}})));}
  while(s.pending.length>=4){const n=BT.number(s.pending);if(n>1048576)throw Error('Frame bound');if(s.pending.length<n+4)break;const b=s.pending.slice(4,n+4);s.pending=s.pending.slice(n+4);if(n)await BT.receive(s,b);}
  WT.render();
 }).catch(s.fail);};
 dc.onclose=()=>{s.closed=true;s.queue.then(()=>{if(s.pending.length||!s.payloadVerified)s.fail('Close before complete verified stream');WT.render();});WT.render();};
 dc.onerror=e=>s.fail(e.error?.message||'Data channel error');
};
BT.sha=async b=>new Uint8Array(await crypto.subtle.digest('SHA-1',b));
BT.receive=async(s,b)=>{
 if(b[0]===20){await BT.metadata(s,b);return;}
 if(b[0]===5){if(b.length!==2||b[1]!==192)throw Error('Expected both pieces');s.bitfield=true;return;}
 if(b[0]===1){if(b.length!==1)throw Error('Unchoke length');s.unchoked=true;BT.request(s);return;}
 if(b[0]===7){await BT.piece(s,b);return;}
 if(b[0]===0){s.unchoked=false;return;}
};
JS
