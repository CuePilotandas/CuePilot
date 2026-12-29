let token=localStorage.getItem("cuepilot-token")||"";
const $=id=>document.getElementById(id);
async function api(path,opts={}){
  opts.headers={...(opts.headers||{}),...(token?{Authorization:"Bearer "+token}:{})};
  if(opts.body)opts.headers["Content-Type"]="application/json";
  const r=await fetch(path,opts);const data=await r.json();
  if(!r.ok)throw Error(data.detail||"Request failed");return data;
}
function esc(s){return String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]))}
async function status(){try{const s=await api("/api/status");$("connection").textContent="Agent online";$("cpu").textContent=s.cpu_percent+"%";$("ram").textContent=s.ram_percent+"%";$("jobs").textContent=s.job_count}catch{$("connection").textContent="Agent offline"}}
async function tracks(){
  try{
    const rows=await api("/api/tracks");
    $("tracks").innerHTML=rows.length?rows.map(t=>'<div class="track"><div><b>'+esc(t.title||t.path)+'</b><br><small>'+esc(t.artist||"Unknown artist")+' · '+esc(t.status)+' · '+(t.bpm?esc(t.bpm)+" BPM":"BPM pending")+' · '+esc(t.key||"key pending")+'</small></div><button data-analyze="'+t.id+'">Analyse</button></div>').join(""):"No tracks added.";
    document.querySelectorAll("[data-analyze]").forEach(b=>b.onclick=()=>analyseTrack(Number(b.dataset.analyze)));
  }catch(e){$("tracks").textContent=e.message}
}
async function analyseTrack(id){try{const r=await api("/api/tracks/"+id+"/analyze",{method:"POST"});$("importmsg").textContent="Analysis job "+r.job_id+" queued.";await tracks();await status()}catch(e){$("importmsg").textContent=e.message}}
$("pair").onclick=async()=>{try{const r=await api("/api/pair",{method:"POST",body:JSON.stringify({pin:$("pin").value,device_name:"CuePilot Web"})});token=r.token;localStorage.setItem("cuepilot-token",token);$("pairmsg").textContent="Paired.";await tracks()}catch(e){$("pairmsg").textContent=e.message}};
$("add").onclick=async()=>{try{await api("/api/tracks",{method:"POST",body:JSON.stringify({path:$("path").value})});$("path").value="";await tracks()}catch(e){alert(e.message)}};
async function importPlaylist(provider){
  try{
    const r=await api("/api/import/"+provider,{method:"POST",body:JSON.stringify({url:$("playlistUrl").value})});
    const m=await api("/api/imports/"+r.import_id+"/match",{method:"POST"});
    $("importmsg").textContent=provider+" imported "+r.item_count+" entries; matched "+m.matched+" of "+m.total+" to local files.";
  }catch(e){$("importmsg").textContent=e.message}
}
$("spotifyImport").onclick=()=>importPlaylist("spotify");
$("youtubeImport").onclick=()=>importPlaylist("youtube");
$("refresh").onclick=tracks;
$("export").onclick=async()=>{try{const r=await api("/api/export/rekordbox",{method:"POST",body:JSON.stringify({destination:$("destination").value})});$("exportmsg").textContent="Exported "+r.exported+" tracks: "+r.path}catch(e){$("exportmsg").textContent=e.message}};
status();setInterval(status,3000);if(token)tracks();
