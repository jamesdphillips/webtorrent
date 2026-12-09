cat <<'JS'
BT.metadata=async(s,b)=>{
 if(b.length<3)throw Error('Short extension');if(b[1]!==0&&b[1]!==1)return;
 const q=BT.decode(b.subarray(2)),v=q.value;
 if(b[1]===0){if(!v.m||!Number.isInteger(v.m.ut_metadata)||v.m.ut_metadata<1||v.m.ut_metadata>255||v.metadata_size!==20129)throw Error('Metadata extension/size');if(s.metaSize)throw Error('Duplicate metadata map');s.metaSize=v.metadata_size;s.remoteMeta=v.m.ut_metadata;BT.send(s,20,BT.join(Uint8Array.of(s.remoteMeta),BT.encode({msg_type:0,piece:0})));return;}
 const part=s.metaParts.length,body=b.subarray(2+q.end);
 if(v.msg_type!==1||v.piece!==part||part>1||v.total_size!==s.metaSize||body.length!==Math.min(16384,s.metaSize-part*16384))throw Error('Metadata response bounds');
 s.metaData=s.metaData||[];s.metaData.push(body);s.metaParts.push(part);
 if(part===0){BT.send(s,20,BT.join(Uint8Array.of(s.remoteMeta),BT.encode({msg_type:0,piece:1})));return;}
 s.info=BT.join(...s.metaData);if(!BT.same(await BT.sha(s.info),s.hash))throw Error('Metadata SHA-1 mismatch');
 const info=BT.decode(s.info);if(info.end!==s.info.length||info.value.length!==40000||info.value.name!=='tiny'||info.value['piece length']!==32768||info.value.pieces?.length!==40||info.value.padding?.length!==20000||info.value.private!==1)throw Error('Unexpected verified info dictionary');
 s.pieceHashes=BT.text(info.value.pieces);s.metadataVerified=true;s.output=new Uint8Array(40000);s.requested=new Map();s.pieceBytes=[0,0];BT.send(s,2);BT.request(s);WT.render();
};
BT.request=s=>{
 if(!s.metadataVerified||!s.unchoked||s.requestsSent)return;s.requestsSent=true;
 for(const [piece,offset,size]of [[0,0,16384],[0,16384,16384],[1,0,7232]]){s.requested.set(piece+':'+offset,size);BT.send(s,6,BT.join(BT.u32(piece),BT.u32(offset),BT.u32(size)));}
};
BT.piece=async(s,b)=>{
 if(!s.metadataVerified||b.length<10)throw Error('Unexpected piece');const piece=BT.number(b,1),offset=BT.number(b,5),size=b.length-9,key=piece+':'+offset;
 if(s.requested.get(key)!==size)throw Error('Unrequested/duplicate piece block');s.requested.delete(key);s.output.set(b.subarray(9),piece*32768+offset);s.blocks.push(key+':'+size);s.received+=size;s.pieceBytes[piece]+=size;
 const length=piece===0?32768:7232;if(s.pieceBytes[piece]===length){const data=s.output.subarray(piece*32768,piece*32768+length);if(!BT.same(await BT.sha(data),s.pieceHashes.subarray(piece*20,piece*20+20)))throw Error('Piece SHA-1 mismatch');s.pieces.push(piece);BT.send(s,4,BT.u32(piece));}
 if(s.received===40000){if(s.requested.size||s.pieces.length!==2||!s.output.every((x,i)=>x===i%256))throw Error('Payload verification');s.payloadVerified=true;s.closeRequested=true;s.dc.close();}WT.render();
};
JS
