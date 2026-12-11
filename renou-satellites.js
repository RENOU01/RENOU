/* RENOU · Rastreador Starlink con OMM + SGP4 */
(function(){
'use strict';
const DATA_URL='data/active-satellites.csv';
const META_URL='data/active-satellites-meta.json';
let categoryFilter='all';
const OBS_FALLBACK={Montevideo:[-34.90,-56.19]};
let records=[],map=null,markers=null,observerName='Montevideo',timer=null,busy=false,lastMeta=null;
const $=id=>document.getElementById(id);
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function parseCSV(text){
 const rows=[];let row=[],field='',quoted=false;
 for(let i=0;i<text.length;i++){
  const c=text[i];
  if(quoted){if(c==='"'&&text[i+1]==='"'){field+='"';i++;}else if(c==='"')quoted=false;else field+=c;}
  else if(c==='"')quoted=true;
  else if(c===','){row.push(field);field='';}
  else if(c==='\n'){row.push(field);if(row.some(v=>v!==''))rows.push(row);row=[];field='';}
  else if(c!=='\r')field+=c;
 }
 if(field!==''||row.length){row.push(field);rows.push(row);}
 if(rows.length<2)throw new Error('El archivo orbital está vacío o incompleto.');
 const headers=rows.shift().map(x=>x.trim());
 return rows.map(values=>{const o={};headers.forEach((h,i)=>o[h]=(values[i]??'').trim());return o;});
}
function num(o,k,d=0){const v=Number(o[k]);return Number.isFinite(v)?v:d;}
function initMap(){
 if(!window.L||map)return;
 map=L.map('renou-sat-map',{scrollWheelZoom:false,preferCanvas:true}).setView([-32.7,-56.0],5);
 L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{subdomains:['a','b','c'],maxZoom:19,attribution:'© <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener noreferrer">OpenStreetMap</a> contributors'}).addTo(map);
 markers=L.layerGroup().addTo(map);
}
function observerCoords(){
 const known=typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:OBS_FALLBACK;
 return known[observerName]||known.Montevideo||[-34.90,-56.19];
}
function makeSatrec(o){
 const omm={
  OBJECT_NAME:o.OBJECT_NAME||'STARLINK',
  OBJECT_ID:o.OBJECT_ID||'',
  EPOCH:(/[zZ]|[+-]\d{2}:?\d{2}$/.test(o.EPOCH)?o.EPOCH:o.EPOCH+'Z'),
  MEAN_MOTION:num(o,'MEAN_MOTION'),
  ECCENTRICITY:num(o,'ECCENTRICITY'),
  INCLINATION:num(o,'INCLINATION'),
  RA_OF_ASC_NODE:num(o,'RA_OF_ASC_NODE'),
  ARG_OF_PERICENTER:num(o,'ARG_OF_PERICENTER'),
  MEAN_ANOMALY:num(o,'MEAN_ANOMALY'),
  EPHEMERIS_TYPE:num(o,'EPHEMERIS_TYPE'),
  CLASSIFICATION_TYPE:o.CLASSIFICATION_TYPE||'U',
  NORAD_CAT_ID:num(o,'NORAD_CAT_ID'),
  ELEMENT_SET_NO:num(o,'ELEMENT_SET_NO'),
  REV_AT_EPOCH:num(o,'REV_AT_EPOCH'),
  BSTAR:num(o,'BSTAR'),
  MEAN_MOTION_DOT:num(o,'MEAN_MOTION_DOT'),
  MEAN_MOTION_DDOT:num(o,'MEAN_MOTION_DDOT')
 };
 try{return window.satellite.json2satrec(omm);}catch(_){return null;}
}
async function loadData(){
 const status=$('renou-sat-status');
 if(status)status.textContent='Cargando elementos orbitales y motor SGP4…';
 const response=await fetch(DATA_URL+'?v='+Date.now(),{cache:'no-store'});
 if(!response.ok)throw new Error('No está disponible la última descarga orbital (HTTP '+response.status+').');
 const csv=await response.text(),raw=parseCSV(csv);
 const next=[];
 for(const o of raw){
  if(!o.EPOCH||!Number(o.MEAN_MOTION)||!Number(o.NORAD_CAT_ID))continue;
  const name=o.OBJECT_NAME||'SATÉLITE ACTIVO',id=String(o.NORAD_CAT_ID);
  const category=(id==='25544'||/\bISS\b|ZARYA/i.test(name))?'iss':(/^STARLINK/i.test(name)?'starlink':'other');
  const satrec=makeSatrec(o);if(satrec)next.push({name,id,category,epoch:o.EPOCH,satrec});
 }
 if(next.length<100)throw new Error('El catálogo de satélites activos no superó la validación mínima.');
 if(!next.some(r=>r.category==='iss'))throw new Error('El catálogo recibido no incluye la ISS (NORAD 25544).');
 records=next;
 try{const m=await fetch(META_URL+'?v='+Date.now(),{cache:'no-store'});if(m.ok)lastMeta=await m.json();}catch(_){}
 if(status)status.textContent='Catálogo activo cargado: '+records.length.toLocaleString('es-UY')+' objetos · Starlink '+records.filter(r=>r.category==='starlink').length.toLocaleString('es-UY')+' · ISS '+records.filter(r=>r.category==='iss').length+'. Calculando posiciones…';
}
function calculate(){
 if(!records.length)return {visible:[],regional:[],ok:0,failed:0,firstError:''};
 if(!window.satellite)throw new Error('No se cargó el motor orbital SGP4.');
 const sat=window.satellite,coords=observerCoords(),lat=coords[0],lon=coords[1],now=new Date(),gmst=sat.gstime(now);
 const observerGd={latitude:sat.degreesToRadians(lat),longitude:sat.degreesToRadians(lon),height:0};
 const visible=[],regional=[];let ok=0,failed=0,firstError='';
 for(const r of records){
  try{
   const pv=sat.propagate(r.satrec,now);
   if(!pv||!pv.position||!pv.velocity){failed++;if(!firstError)firstError='propagate devolvió posición nula (error '+(r.satrec.error??'sin código')+')';continue;}
   ok++;
   const ecf=sat.eciToEcf(pv.position,gmst);
   const look=sat.ecfToLookAngles(observerGd,ecf);
   const elevation=sat.radiansToDegrees(look.elevation);
   const geo=sat.eciToGeodetic(pv.position,gmst);
   const satItem={name:r.name,id:r.id,category:r.category,lat:sat.radiansToDegrees(geo.latitude),lon:sat.radiansToDegrees(geo.longitude),height:geo.height,az:sat.radiansToDegrees(look.azimuth),el:elevation,speed:Math.sqrt(pv.velocity.x**2+pv.velocity.y**2+pv.velocity.z**2)};
   if(Number.isFinite(satItem.lat)&&Number.isFinite(satItem.lon)&&satItem.lat>=-42&&satItem.lat<=-24&&satItem.lon>=-66&&satItem.lon<=-47)regional.push(satItem);
   if(Number.isFinite(elevation)&&elevation>=10)visible.push(satItem);
  }catch(e){failed++;if(!firstError)firstError=e&&e.message?e.message:String(e);}
 }
 return {visible:visible.sort((a,b)=>b.el-a.el),regional:regional.sort((a,b)=>b.el-a.el),ok,failed,firstError};
}
function render(){
 const result=calculate(),allVisible=result.visible,allRegional=result.regional;
 const visible=categoryFilter==='all'?allVisible:allVisible.filter(s=>s.category===categoryFilter);
 const regional=categoryFilter==='all'?allRegional:allRegional.filter(s=>s.category===categoryFilter);
 const count=$('renou-sat-count'),total=$('renou-sat-total'),stamp=$('renou-sat-now'),list=$('renou-sat-list'),status=$('renou-sat-status');
 if(count)count.textContent=visible.length.toLocaleString('es-UY');
 if(total)total.textContent=records.length.toLocaleString('es-UY');
 if(stamp)stamp.textContent=new Date().toLocaleTimeString('es-UY',{hour:'2-digit',minute:'2-digit',second:'2-digit'});
 if(markers){
  markers.clearLayers();
  regional.slice(0,500).forEach(s=>{
   const markerColor=s.category==='iss'?'#ffcf40':(s.category==='starlink'?'#39FF14':'#55b8ff');
   const marker=L.circleMarker([s.lat,s.lon],{radius:s.category==='iss'?8:(s.el>=10?6:4),weight:1,color:'#d7f7ff',fillColor:markerColor,fillOpacity:.92});
   marker.bindPopup('<strong>'+esc(s.name)+'</strong><br>NORAD: '+esc(s.id)+'<br>Altitud: '+s.height.toFixed(1)+' km<br>Elevación desde '+esc(observerName)+': '+s.el.toFixed(1)+'°');
   marker.addTo(markers);
  });
 }
 if(list){
  if(regional.length)list.innerHTML=regional.slice(0,40).map(s=>'<div class="renou-sat-row"><div><strong>'+esc(s.category==='iss'?'★ ESTACIÓN ESPACIAL INTERNACIONAL · ISS':s.name)+'</strong><small>NORAD '+esc(s.id)+' · '+(s.category==='starlink'?'Starlink':(s.category==='iss'?'Estación espacial':'Satélite activo'))+' · Alt. '+s.height.toFixed(0)+' km<br>Az. '+s.az.toFixed(0)+'° · Vel. '+s.speed.toFixed(2)+' km/s</small></div><div class="renou-sat-elev">'+s.el.toFixed(1)+'°<small style="display:block;font:400 9px Inter,sans-serif;color:#91aabd">'+(s.el>=10?'sobre horizonte':'bajo horizonte')+'</small></div></div>').join('');
  else list.innerHTML='<div class="renou-sat-empty">No hay satélites de esta categoría dentro de la región cartográfica en este instante. El catálogo sigue activo.</div>';
 }
 const downloaded=lastMeta&&lastMeta.downloaded_at?new Date(lastMeta.downloaded_at).toLocaleString('es-UY',{dateStyle:'short',timeStyle:'short',timeZone:'UTC'}):'fecha no disponible';
 if(status){
  if(!result.ok)status.textContent='Error de propagación SGP4: 0/'+records.length+' posiciones válidas. '+(result.firstError||'Verificá la carga de elementos orbitales.');
  else status.textContent='SGP4: '+result.ok.toLocaleString('es-UY')+' posiciones calculadas · '+visible.length+' sobre 10° desde '+observerName+' · '+allRegional.length+' en región Uruguay ('+regional.length+' en filtro actual) · Starlink '+records.filter(r=>r.category==='starlink').length.toLocaleString('es-UY')+' · ISS incluida · catálogo actualizado '+downloaded+' UTC'+(result.failed?' · '+result.failed+' sin propagar':'')+'.';
 }
}
async function refresh(){
 if(busy)return;busy=true;
 const btn=$('renou-sat-refresh');if(btn)btn.disabled=true;
 try{if(!window.satellite)throw new Error('No se cargó el motor SGP4. Revisá la conexión con el CDN y volvé a intentar.');if(!records.length)await loadData();render();}
 catch(e){console.error('RENOU satélites:',e);const status=$('renou-sat-status');if(status)status.textContent=e.message||'No se pudo calcular la posición de los satélites.';const list=$('renou-sat-list');if(list)list.innerHTML='<div class="renou-sat-empty">No fue posible cargar el catálogo orbital de satélites activos. Se volverá a intentar al actualizar manualmente.</div>';}
 finally{busy=false;if(btn)btn.disabled=false;}
}
function init(){
 const root=$('renou-satellites');if(!root||root.dataset.ready==='1')return;
 root.dataset.ready='1';
 const select=$('renou-sat-dept');
 const depts=Object.keys(typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:OBS_FALLBACK).sort((a,b)=>a.localeCompare(b,'es'));
 if(select){select.innerHTML=depts.map(d=>'<option value="'+esc(d)+'"'+(d==='Montevideo'?' selected':'')+'>'+esc(d)+'</option>').join('');select.addEventListener('change',()=>{observerName=select.value;render();});}
 initMap();
 const filter=$('renou-sat-filter');if(filter)filter.addEventListener('change',()=>{categoryFilter=filter.value;render();});
 const btn=$('renou-sat-refresh');if(btn)btn.addEventListener('click',refresh);
 refresh();
 timer=window.setInterval(()=>{if(document.visibilityState==='visible'){try{render();}catch(e){const status=$('renou-sat-status');if(status)status.textContent=e.message||'Error al calcular órbitas.';}}},10000);
}
window.addEventListener('load',init,{once:true});
})();
