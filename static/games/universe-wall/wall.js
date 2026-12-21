/* The Universe on the Wall (/science-lab/universe-on-the-wall/). Teddy Rook's lab. Three hands-on pictures of the holographic
   idea: an object in a curved disk and its record on the edge, two regions joined by a neck, and a box's volume against its walls.
   Finished missions are remembered in this browser through TRBLab.store. */
(function(){
"use strict";
var root=document.getElementById("uow"),$=function(id){return document.getElementById(id)};
if(!root)return;
var TAU=Math.PI*2,MAXR=.96;
var store=window.TRBLab?window.TRBLab.store("universe-wall"):{get:function(k,d){return d},set:function(){}},kept=store.get("done",{});
function mark(m){var li=root.querySelector('[data-m="'+m+'"]');if(li&&!li.classList.contains("done")){li.classList.add("done");li.setAttribute("aria-label",li.textContent+" Done.")}}
function done(m){mark(m);if(!kept[m]){kept[m]=1;store.set("done",kept)}}
Object.keys(kept).forEach(mark);

/* ---------- curved tiling: seven-sided tiles, three at a corner ---------- */
function mirror(a,b){ // reflection across the shortest path through a and b
  var det=a[0]*b[1]-a[1]*b[0];
  if(Math.abs(det)<1e-9)return null;
  var A=(a[0]*a[0]+a[1]*a[1]+1)/2,B=(b[0]*b[0]+b[1]*b[1]+1)/2;
  var c=[(A*b[1]-B*a[1])/det,(B*a[0]-A*b[0])/det];
  return{c:c,r2:c[0]*c[0]+c[1]*c[1]-1};
}
function flip(m,p){var x=p[0]-m.c[0],y=p[1]-m.c[1],k=m.r2/(x*x+y*y);return[m.c[0]+x*k,m.c[1]+y*k]}
var tiles=(function(){
  var p=7,t1=Math.tan(Math.PI/2-Math.PI/3),t2=Math.tan(Math.PI/p),d=Math.sqrt((t1-t2)/(t1+t2)),v=[],i;
  for(i=0;i<p;i++)v.push([d*Math.cos(TAU*i/p+.2),d*Math.sin(TAU*i/p+.2)]);
  var out=[{c:[0,0],v:v}],seen={"0,0":1},front=out.slice();
  for(var g=0;g<5;g++){
    var next=[];
    front.forEach(function(t){for(var i=0;i<p;i++){
      var m=mirror(t.v[i],t.v[(i+1)%p]);if(!m)continue;
      var c=flip(m,t.c),k=Math.round(c[0]*2000)+","+Math.round(c[1]*2000);
      if(seen[k])continue;seen[k]=1;
      next.push({c:c,v:t.v.map(function(q){return flip(m,q)})});
    }});
    out=out.concat(next);front=next;
  }
  return out;
})();

/* ---------- the disk ---------- */
var cv=$("uDisk"),cx=cv.getContext("2d"),SZ=560,C=SZ/2,R=196,bg=null;
var obj=[.5,-.28],secret=null,erase=0,dir=90;
function setup(){
  var dpr=Math.min(window.devicePixelRatio||1,2);
  cv.width=cv.height=SZ*dpr;cx.setTransform(dpr,0,0,dpr,0,0);
  bg=document.createElement("canvas");bg.width=bg.height=SZ*dpr;
  var b=bg.getContext("2d");b.setTransform(dpr,0,0,dpr,0,0);
  b.fillStyle="#10243a";b.fillRect(0,0,SZ,SZ);
  b.beginPath();b.arc(C,C,R,0,TAU);b.fillStyle="#17334f";b.fill();
  b.save();b.clip();b.strokeStyle="rgba(150,195,225,.42)";
  tiles.forEach(function(t){
    b.lineWidth=Math.max(.35,1.3*(1-t.c[0]*t.c[0]-t.c[1]*t.c[1]));
    b.beginPath();
    for(var i=0;i<7;i++){
      var p=t.v[i],q=t.v[(i+1)%7],m=mirror(p,q);
      b.moveTo(C+p[0]*R,C+p[1]*R);
      if(!m){b.lineTo(C+q[0]*R,C+q[1]*R);continue}
      var a0=Math.atan2(p[1]-m.c[1],p[0]-m.c[0]),a1=Math.atan2(q[1]-m.c[1],q[0]-m.c[0]);
      var dd=((a1-a0)%TAU+TAU)%TAU;
      b.arc(C+m.c[0]*R,C+m.c[1]*R,Math.sqrt(m.r2)*R,a0,a1,dd>Math.PI);
    }
    b.stroke();
  });
  b.restore();
}
function glow(p,th){var r2=p[0]*p[0]+p[1]*p[1];return(1-r2)/(1+r2-2*(p[0]*Math.cos(th)+p[1]*Math.sin(th)))}
function high(P){return 66*(1-Math.exp(-P/3))}
function gapDir(){var a=-dir*Math.PI/180;return[Math.cos(a),Math.sin(a),a]} // 90 = top
function inGap(th){if(!erase)return false;var g=gapDir();return Math.cos(th-g[2])>Math.cos(erase/100*Math.PI)}
// lost if the object is on the gap's side of the shortest path joining the gap's ends
function lost(p){if(!erase)return false;var g=gapDir(),h=erase/100*Math.PI;return(p[0]*p[0]+p[1]*p[1]+1)*Math.cos(h)<2*(p[0]*g[0]+p[1]*g[1])}
function spotWidth(r){if(r<3-2*Math.SQRT2)return 360;return 2*Math.acos(Math.max(-1,Math.min(1,(4*r-1-r*r)/(2*r))))*180/Math.PI}

function shade(){
  if(!erase)return;
  var g=gapDir(),h=erase/100*Math.PI,co=Math.cos(h);
  cx.save();cx.beginPath();cx.arc(C,C,R,0,TAU);cx.clip();
  cx.fillStyle="rgba(5,10,18,.72)";cx.strokeStyle="#ff8f7a";cx.lineWidth=2.5;
  if(Math.abs(co)<.012){
    cx.translate(C,C);cx.rotate(g[2]);cx.fillRect(0,-R,R,2*R);
    cx.beginPath();cx.moveTo(0,-R);cx.lineTo(0,R);cx.stroke();
  }else{
    var x=C+g[0]/co*R,y=C+g[1]/co*R,rr=Math.abs(Math.tan(h))*R;
    cx.beginPath();
    if(co<0)cx.rect(0,0,SZ,SZ);
    cx.moveTo(x+rr,y);cx.arc(x,y,rr,0,TAU);cx.fill("evenodd");
    cx.beginPath();cx.arc(x,y,rr,0,TAU);cx.stroke();
  }
  cx.restore();
}
function draw(){
  cx.drawImage(bg,0,0,SZ,SZ);shade();
  var src=secret||obj,N=360,i,th,P,h;
  for(i=0;i<N;i++){
    th=i/N*TAU;if(inGap(th))continue;
    P=glow(src,th);h=high(P);
    cx.strokeStyle="rgba(255,184,77,"+(.38+.62*(1-Math.exp(-P/2)))+")";cx.lineWidth=2.7;
    cx.beginPath();cx.moveTo(C+Math.cos(th)*(R+5),C+Math.sin(th)*(R+5));
    cx.lineTo(C+Math.cos(th)*(R+5+h),C+Math.sin(th)*(R+5+h));cx.stroke();
  }
  cx.strokeStyle="#dcebf5";cx.lineWidth=3;
  for(i=0;i<N;i++){th=(i+.5)/N*TAU;if(inGap(th))continue;cx.beginPath();cx.arc(C,C,R+2,th-.0095,th+.0095);cx.stroke()}
  if(secret){ // outline of the player's own guess
    cx.strokeStyle="#7fe0d0";cx.lineWidth=2.5;cx.beginPath();
    for(i=0;i<=N;i++){th=i/N*TAU;h=R+5+high(glow(obj,th));cx.lineTo(C+Math.cos(th)*h,C+Math.sin(th)*h)}
    cx.stroke();
  }
  var gone=!secret&&lost(obj),X=C+obj[0]*R,Y=C+obj[1]*R;
  cx.beginPath();cx.arc(X,Y,11,0,TAU);cx.lineWidth=3;
  if(gone||secret){cx.strokeStyle="#7fe0d0";cx.setLineDash([5,4]);cx.stroke();cx.setLineDash([])}
  else{cx.fillStyle="#7fe0d0";cx.fill();cx.strokeStyle="#10243a";cx.stroke()}
}
function say(t){$("uSay").textContent=t}
function refresh(acted){
  draw();
  var r=Math.hypot(obj[0],obj[1]),w=spotWidth(r),gone=lost(obj);
  $("uDist").textContent=(2*Math.atanh(r)).toFixed(2)+" units";
  $("uWidth").textContent=w>=360?"Whole wall":Math.round(w)+"°";
  $("uRead").textContent=secret?"Hunting":gone?"No, it's lost":"Yes";
  $("uEraseV").textContent=erase+"%";
  $("uDirV").textContent=dir+"°"+(dir==90?" (top)":dir==0?" (right)":dir==180?" (left)":dir==270?" (bottom)":"");
  if(!acted||secret)return;
  if(gone)say("The object is in the shaded region, so the wall that's left can't describe it.");
  else if(erase>=1)say("Part of the wall is gone, but what's left still describes the object.");
  else if(r<.035)say("Dead center: the record is spread evenly over the whole wall.");
  else if(r>.8)say("Close to the wall: the record is a small, sharp spot.");
  else say("Move toward the center and the spot spreads out. Move toward the wall and it sharpens.");
  if(r<.035&&!erase)done("even");
  if(erase>=45&&!gone)done("keep");
  if(erase>0&&erase<=10&&gone)done("lose");
}
function place(x,y){var r=Math.hypot(x,y);if(r>MAXR){x*=MAXR/r;y*=MAXR/r}if(r<.03){x=y=0}obj=[x,y];refresh(true)}
function fromEvent(e){var b=cv.getBoundingClientRect(),k=SZ/b.width;place(((e.clientX-b.left)*k-C)/R,((e.clientY-b.top)*k-C)/R)}
var drag=false;
cv.addEventListener("pointerdown",function(e){drag=true;try{cv.setPointerCapture(e.pointerId)}catch(_){ }fromEvent(e)});
cv.addEventListener("pointermove",function(e){if(drag)fromEvent(e)});
["pointerup","pointercancel"].forEach(function(n){cv.addEventListener(n,function(){drag=false})});
cv.addEventListener("keydown",function(e){
  var s=e.shiftKey?.01:.04,d={ArrowLeft:[-s,0],ArrowRight:[s,0],ArrowUp:[0,-s],ArrowDown:[0,s]}[e.key];
  if(d){e.preventDefault();place(obj[0]+d[0],obj[1]+d[1])}
});
function hunting(on){
  $("uHide").hidden=on;$("uCheck").hidden=$("uQuit").hidden=!on;
  $("uErase").disabled=$("uDir").disabled=on;
}
$("uHide").onclick=function(){
  erase=0;$("uErase").value=0;
  var r,a;do{r=.25+Math.random()*.6;a=Math.random()*TAU;secret=[r*Math.cos(a),r*Math.sin(a)]}while(Math.hypot(secret[0]-obj[0],secret[1]-obj[1])<.35);
  hunting(true);refresh();say("The gold glow belongs to a hidden object. Drag your marker until the green outline matches it.");
};
$("uCheck").onclick=function(){
  var d=Math.hypot(secret[0]-obj[0],secret[1]-obj[1]);
  if(d<.08){obj=secret;secret=null;hunting(false);done("find");refresh();say("Found it! You located the object using nothing but the wall.");return}
  var rs=Math.hypot(secret[0],secret[1]),ro=Math.hypot(obj[0],obj[1]);
  var da=Math.abs(Math.atan2(secret[0]*obj[1]-secret[1]*obj[0],secret[0]*obj[0]+secret[1]*obj[1]));
  say(da>.2||ro<.03?"Not yet. Line up the direction first: your outline should bulge where the glow is tallest.":ro<rs?"Right direction, but your outline is too spread out. Move toward the wall.":"Right direction, but your outline is too sharp. Move toward the center.");
};
$("uQuit").onclick=function(){obj=secret;secret=null;hunting(false);refresh();say("Here's where it was. Try another one.")};
$("uErase").oninput=function(){erase=+this.value;refresh(true)};
$("uDir").oninput=function(){dir=+this.value;refresh(true)};

/* ---------- the neck ---------- */
function neck(acted){
  var E=+$("uEnt").value/100,Rr=72,L=E>0?1+Math.log(1/E)/2:Infinity;
  var d=E>0?184+46*Math.log(1/E):410,xl=320-d/2,xr=320+d/2,s="";
  var fill='fill="#24507a" stroke="#dcebf5" stroke-width="2.5"';
  if(E===0)s='<circle cx="'+xl+'" cy="110" r="72" '+fill+'/><circle cx="'+xr+'" cy="110" r="72" '+fill+'/>';
  else{
    var b=.75,jx=Rr*Math.cos(b),jy=Rr*Math.sin(b),w=Math.max(1.5,44*E),a=xl+jx,c=xr-jx,k=(320-a)*.6;
    s='<path '+fill+' d="M'+a+' '+(110-jy)+' A72 72 0 1 0 '+a+' '+(110+jy)+
      ' C'+(a+k*.6)+' '+(110+w+4*E)+' '+(320-k*.6)+' '+(110+w)+' 320 '+(110+w)+
      ' C'+(320+k*.6)+' '+(110+w)+' '+(c-k*.6)+' '+(110+w+4*E)+' '+c+' '+(110+jy)+
      ' A72 72 0 1 0 '+c+' '+(110-jy)+
      ' C'+(c-k*.6)+' '+(110-w-4*E)+' '+(320+k*.6)+' '+(110-w)+' 320 '+(110-w)+
      ' C'+(320-k*.6)+' '+(110-w)+' '+(a+k*.6)+' '+(110-w-4*E)+' '+a+' '+(110-jy)+'Z"/>';
    var n=Math.max(1,Math.round(14*E));
    for(var i=0;i<n;i++){var f=n===1?0:i/(n-1)*2-1,y0=110+f*34,y1=110+f*w*.8;
      s+='<path d="M'+xl+' '+y0+' Q'+(320-(320-xl)*.4)+' '+y1+' 320 '+y1+' Q'+(320+(xr-320)*.4)+' '+y1+' '+xr+' '+y0+'" fill="none" stroke="#ffb84d" stroke-width="1.6"/>'}
  }
  $("uNeck").innerHTML=s;
  $("uEntV").textContent=Math.round(E*100)+"%";
  $("uArea").textContent=Math.round(E*100)+"% of full";
  $("uLen").textContent=E>0?L.toFixed(1)+"× the start":"No path left";
  if(acted&&E===0)done("cut");
}
$("uEnt").oninput=function(){neck(true)};

/* ---------- the box ---------- */
function box(acted){
  var n=+$("uN").value,s=n*11.5,cxx=320,cy=130,ux=[.866*s,.5*s],s1="",i;
  function P(a,b,c){return[(cxx+(a-b)*ux[0]).toFixed(1),(cy+(a+b-1)*ux[1]-(c-.5)*s).toFixed(1)]}
  function face(f,col){s1+='<polygon points="'+[f(0,0),f(1,0),f(1,1),f(0,1)].map(function(p){return p.join(",")}).join(" ")+'" fill="'+col+'" stroke="#10243a" stroke-width="1.5"/>';
    for(i=1;i<n;i++){[[f(i/n,0),f(i/n,1)],[f(0,i/n),f(1,i/n)]].forEach(function(l){s1+='<line x1="'+l[0][0]+'" y1="'+l[0][1]+'" x2="'+l[1][0]+'" y2="'+l[1][1]+'" stroke="#10243a" stroke-width="1"/>'})}}
  face(function(u,v){return P(u,v,1)},"#ffcf85");
  face(function(u,v){return P(u,1,v)},"#e79b34");
  face(function(u,v){return P(1,u,v)},"#b8741a");
  $("uBox").innerHTML=s1;
  var V=n*n*n,S=6*n*n;
  $("uBoxV").textContent=n;$("uVol").textContent=V.toLocaleString("en-US");$("uSur").textContent=S.toLocaleString("en-US");
  $("uVolB").style.width=V/10+"%";$("uSurB").style.width=S/10+"%";
  $("uBoxSay").textContent=n===1?"One cube, six walls. Make it wider.":"Compared with a single cube, volume is "+V.toLocaleString("en-US")+" times bigger, but the walls, and so the information limit, are only "+n*n+" times bigger.";
  if(acted&&n===7)done("box");
}
$("uN").oninput=function(){box(true)};

setup();refresh();say("Move toward the center and the spot spreads out. Move toward the wall and it sharpens.");neck();box();
})();
