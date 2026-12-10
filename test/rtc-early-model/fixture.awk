function die(text){print "FAIL: " text>"/dev/stderr";exit 1}
function copy(a,b,    key){array_clear(b);for(key in a)b[key]=a[key]}
function same(a,b,    key){for(key in a)if(!(key in b)||"x"a[key]!="x"b[key])return 0;for(key in b)if(!(key in a))return 0;return 1}
$1=="fixture-save"{copy(s,ss);copy(p,ps);copy(q,qs);copy(t,ts);answer("SAVED");next}
$1=="fixture-same"{if(!same(s,ss)||!same(p,ps)||!same(q,qs)||!same(t,ts))die("staged request changed live checklist");answer("SAME");next}
$1=="fixture-queue"{
 if(pending["n"]!=$2||stage["role"]!=$3)die("pending bound or staged role")
 if($4!="-")for(i=1;i<=pending["n"];i++)if(pending[i,"nominate"]!=$4)die("stale nomination survived role change")
 answer("QUEUE");next
}
$1=="fixture-learned"{
 if(s["remote-count"]!=$2||triggered!=$3||s["role"]!=$4)die("deferred remote admission")
 answer("LEARNED");next
}
$1=="fixture-selected"{
 p["n"]=1;p[1,"base"]=$2;p[1,"remote"]=$3;p[1,"connection"]=($4=="-"?"":$4)
 p[1,"local-priority"]=2130706431;p[1,"state"]="Succeeded"
 s["selected",1,1]=1;s["state"]="Completed"
 cs["state"]="active";cs["generation"]=s["generation"];cs["base"]=$2;cs["peer"]=$3;cs["connection"]=p[1,"connection"]
 cs["expires"]=10;cs["clock"]=0;cs["due"]=5
 answer("SELECTED");next
}
$1=="fixture-lease"{
 if(cs["expires"]!=10||cs["clock"]!=0||cs["due"]!=5||cs["state"]!="expired")die("request renewed expired own consent")
 answer("LEASE");next
}
$1=="fixture-retire"{previous["live"]=0;array_clear(owned);answer("RETIRED");next}

$1=="fixture-expire"{cs["state"]="expired";answer("EXPIRED");next}
$1=="fixture-admission"{
 if(p["n"]!=$2||triggered||s["role"]!="controlled")die("stranger request altered admission")
 answer("ADMISSION");next
}
$1=="fixture-stage-save"{
 copy(stage,stage_saved);copy(stage_pairs,stage_pairs_saved);copy(pending,pending_saved);copy(nominees,nominees_saved)
 stage_triggered=triggered;stage_conflicts=conflicts;answer("STAGE-SAVED");next
}
$1=="fixture-stage-same"{
 if(!same(stage,stage_saved)||!same(stage_pairs,stage_pairs_saved)||!same(pending,pending_saved)||!same(nominees,nominees_saved)||triggered!=stage_triggered||conflicts!=stage_conflicts)die("stranger changed staged context")
 answer("STAGE-SAME");next
}
$1=="fixture-old-save"{copy(previous,previous_saved);copy(previous_pairs,previous_pairs_saved);answer("OLD-SAVED");next}
$1=="fixture-old-same"{
 if(!same(previous,previous_saved)||!same(previous_pairs,previous_pairs_saved))die("stranger changed retained context")
 answer("OLD-SAME");next
}
$1=="fixture-live-consent"{
 cs["state"]="active";cs["clock"]=$2;cs["expires"]=$2+30000;cs["due"]=$2+5000
 answer("LIVE");next
}
$1=="fixture-binding-save"{
 copy(s,bind_s);copy(p,bind_p);copy(q,bind_q);copy(t,bind_t)
 copy(stage,bind_stage);copy(pending,bind_pending);copy(nominees,bind_nominees)
 copy(previous,bind_previous);copy(previous_pairs,bind_previous_pairs)
 copy(cs,bind_cs);copy(ct,bind_ct);bind_triggered=triggered+0;bind_conflicts=conflicts+0
 answer("BOUND-SAVED");next
}
$1=="fixture-binding-same"{
 if(!same(s,bind_s)||!same(p,bind_p)||!same(q,bind_q)||!same(t,bind_t)||
 !same(stage,bind_stage)||!same(pending,bind_pending)||!same(nominees,bind_nominees)||
 !same(previous,bind_previous)||!same(previous_pairs,bind_previous_pairs)||
 !same(cs,bind_cs)||!same(ct,bind_ct)||triggered+0!=bind_triggered||conflicts+0!=bind_conflicts)
  die("stranger second fragment changed bound role/clock/nomination/checklist/consent")
 answer("BOUND-SAME");next
}
