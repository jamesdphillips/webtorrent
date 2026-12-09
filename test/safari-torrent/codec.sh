cat <<'JS'
window.BT={};
BT.text=s=>Uint8Array.from(s,c=>c.charCodeAt(0));
BT.join=(...a)=>{const b=new Uint8Array(a.reduce((n,x)=>n+x.length,0));let at=0;for(const x of a){b.set(x,at);at+=x.length;}return b;};
BT.u32=n=>Uint8Array.of(n>>>24,(n>>>16)&255,(n>>>8)&255,n&255);
BT.number=(b,at=0)=>new DataView(b.buffer,b.byteOffset+at,4).getUint32(0);
BT.same=(a,b)=>a.length===b.length&&a.every((x,i)=>x===b[i]);
BT.hex=b=>Array.from(b,x=>x.toString(16).padStart(2,'0')).join('');
BT.encode=v=>{
 if(Number.isSafeInteger(v)&&v>=0)return BT.text('i'+v+'e');
 if(typeof v==='string')v=BT.text(v);
 if(v instanceof Uint8Array)return BT.join(BT.text(v.length+':'),v);
 if(v&&typeof v==='object')return BT.join(BT.text('d'),...Object.keys(v).sort().flatMap(k=>[BT.encode(k),BT.encode(v[k])]),BT.text('e'));
 throw Error('Unsupported bencode value');
};
BT.decode=b=>{
 let at=0;
 const string=()=>{let count='';while(at<b.length&&b[at]!==58)count+=String.fromCharCode(b[at++]);if(!/^(0|[1-9][0-9]*)$/.test(count)||b[at++]!==58)throw Error('Bad bencode string');const n=Number(count);if(!Number.isSafeInteger(n)||at+n>b.length)throw Error('Short bencode string');const s=String.fromCharCode(...b.subarray(at,at+n));at+=n;return s;};
 const value=depth=>{
  if(depth>8||at>=b.length)throw Error('Bencode depth/length');
  if(b[at]===100){at++;const o=Object.create(null);while(at<b.length&&b[at]!==101){const k=string();if(k in o)throw Error('Duplicate bencode key');o[k]=value(depth+1);}if(b[at++]!==101)throw Error('Short dictionary');return o;}
  if(b[at]===105){at++;let n='';while(at<b.length&&b[at]!==101)n+=String.fromCharCode(b[at++]);if(!/^(0|[1-9][0-9]*)$/.test(n)||b[at++]!==101||!Number.isSafeInteger(Number(n)))throw Error('Bad bencode integer');return Number(n);}
  return string();
 };
 return {value:value(0),end:at};
};
BT.send=(s,id,body=new Uint8Array())=>{const b=BT.join(Uint8Array.of(id),body);s.dc.send(BT.join(BT.u32(b.length),b));};
JS
