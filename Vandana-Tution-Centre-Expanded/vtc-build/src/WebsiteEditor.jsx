import React,{useEffect,useState} from 'react';
import {supabase} from './lib/supabase';
import {Save,UploadCloud,Image as ImageIcon,ShieldCheck} from 'lucide-react';

const defaults={
 name:'VANDANA TUTION CENTRE',
 founder:'Dinesh Kumar Gupta (D.C. Sir)',
 address:'854, Barkat Nagar, Kisan Marg, Tonk Phatak, Jaipur, Rajasthan',
 phone1:'8058608178',phone2:'9664225138',
 heroTitle:'Build your future with strong concepts.',
 heroText:'Personal guidance, focused learning and structured preparation for school, college and competitive examinations.',
 aboutText:'Vandana Tution Centre supports learners through subject-focused coaching, guided practice and a welcoming learning environment.',
 logoUrl:'',buildingImageUrl:''
};
export default function WebsiteEditor({ownerEmail}){
 const [data,setData]=useState(defaults),[busy,setBusy]=useState(false),[notice,setNotice]=useState(''),[files,setFiles]=useState({});
 const [allowed,setAllowed]=useState(false);
 useEffect(()=>{let live=true;async function load(){
  const {data:{user}}=await supabase.auth.getUser();
  if(!user||user.email?.toLowerCase()!==ownerEmail.toLowerCase()){if(live)setNotice('Owner-only access. Sign in with the authorised owner email.');return;}
  if(live)setAllowed(true);
  const {data:row,error}=await supabase.from('institute_settings').select('value').eq('key','website_content').maybeSingle();
  if(error){if(live)setNotice('Website editor setup pending: '+error.message);return;}
  if(live&&row?.value)setData({...defaults,...row.value});
 }load();return()=>{live=false}},[ownerEmail]);
 function change(e){setData(d=>({...d,[e.target.name]:e.target.value}))}
 async function upload(kind,file){
  if(!file)return;setBusy(true);setNotice('');
  const ext=(file.name.split('.').pop()||'jpg').toLowerCase();
  const path=kind+'/'+crypto.randomUUID()+'.'+ext;
  const {error}=await supabase.storage.from('website-assets').upload(path,file,{upsert:false,contentType:file.type});
  if(error){setNotice(error.message);setBusy(false);return;}
  const {data:pub}=supabase.storage.from('website-assets').getPublicUrl(path);
  setData(d=>({...d,[kind==='logo'?'logoUrl':'buildingImageUrl']:pub.publicUrl}));
  setNotice('Image uploaded. Save website changes to publish it.');setBusy(false);
 }
 async function save(e){
  e.preventDefault();setBusy(true);setNotice('');
  const {error}=await supabase.from('institute_settings').upsert({key:'website_content',value:data,updated_at:new Date().toISOString()},{onConflict:'key'});
  setNotice(error?error.message:'Website details saved. Refresh the public website to see the updated content.');
  setBusy(false);
 }
 if(!allowed)return <section className="admin-section"><h2>Website Editor</h2><p><ShieldCheck size={17}/> Only the authorised owner account can edit website content.</p>{notice&&<p className="form-status">{notice}</p>}</section>;
 return <section className="admin-section">
  <span className="eyebrow dark-eye">OWNER ONLY · WEBSITE MANAGEMENT</span><h2>Website Editor</h2>
  <p className="body-copy">Update institute details and homepage content. Changes are saved to the connected Supabase project.</p>
  <form className="form-card admin-form" onSubmit={save}>
   <h3>Institute profile</h3>
   <label className="field"><span>Institute name</span><input name="name" value={data.name} onChange={change} required/></label>
   <label className="field"><span>Founder / head teacher</span><input name="founder" value={data.founder} onChange={change}/></label>
   <label className="field"><span>Address</span><textarea name="address" value={data.address} onChange={change} rows="2"/></label>
   <div className="form-grid"><label className="field"><span>Phone 1</span><input name="phone1" value={data.phone1} onChange={change}/></label><label className="field"><span>Phone 2</span><input name="phone2" value={data.phone2} onChange={change}/></label></div>
   <h3>Homepage content</h3>
   <label className="field"><span>Main heading</span><input name="heroTitle" value={data.heroTitle} onChange={change}/></label>
   <label className="field"><span>Homepage introduction</span><textarea name="heroText" value={data.heroText} onChange={change} rows="3"/></label>
   <label className="field"><span>About institute text</span><textarea name="aboutText" value={data.aboutText} onChange={change} rows="4"/></label>
   <h3>Logo and institute photo</h3>
   <label className="field"><span>Upload logo (PNG/JPG/SVG)</span><input type="file" accept="image/png,image/jpeg,image/webp,image/svg+xml" onChange={e=>upload('logo',e.target.files?.[0])}/></label>
   {data.logoUrl&&<img src={data.logoUrl} alt="Institute logo preview" style={{maxWidth:150,maxHeight:100,objectFit:'contain'}}/>}
   <label className="field"><span>Upload coaching building photo</span><input type="file" accept="image/png,image/jpeg,image/webp" onChange={e=>upload('building',e.target.files?.[0])}/></label>
   {data.buildingImageUrl&&<img src={data.buildingImageUrl} alt="Institute building preview" style={{maxWidth:'100%',maxHeight:220,objectFit:'cover'}}/>}
   <button className="btn btn-navy" disabled={busy}><Save size={16}/> {busy?'Saving…':'Save website changes'}</button>
   {notice&&<p className="form-status" role="status">{notice}</p>}
  </form>
 </section>;
}
