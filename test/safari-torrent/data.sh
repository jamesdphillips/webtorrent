cat <<'JS'
WT.seedReady=false;WT.seedPeer='-SF0001-123456789012';
WT.init=async()=>{
 WT.payload=Uint8Array.from({length:40000},(_,i)=>i%256);
 const pad=Uint8Array.from({length:20000},(_,i)=>(i*7)%256);
 const sha=async b=>new Uint8Array(await crypto.subtle.digest('SHA-1',b));
 const pieces=BT.join(await sha(WT.payload.subarray(0,32768)),await sha(WT.payload.subarray(32768)));
 WT.info=BT.join(BT.text('d6:lengthi40000e4:name4:tiny7:padding20000:'),pad,BT.text('12:piece lengthi32768e6:pieces40:'),pieces,BT.text('7:privatei1ee'));
 WT.hash=await sha(WT.info);WT.hashHex=BT.hex(WT.hash);WT.seedReady=true;WT.render();
};
WT.init().catch(e=>{WT.error=String(e);WT.render();});
JS
