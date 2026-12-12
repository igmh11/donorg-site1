// Загружает публичные публикации из Supabase. При отсутствии config.js сайт продолжает работать как статический.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const cfg=window.DONORG_CONFIG||{};
if(cfg.supabaseUrl&&cfg.supabaseAnonKey&&!cfg.supabaseUrl.includes('YOUR-')&&!cfg.supabaseAnonKey.includes('YOUR_')){
  const db=createClient(cfg.supabaseUrl,cfg.supabaseAnonKey);
  const host=document.querySelector('#activity .updates');
  if(host){
    const {data:posts,error}=await db.from('posts').select('id,title,category,excerpt,body,image_path,published_at,created_at').eq('status','published').order('published_at',{ascending:false}).limit(30);
    if(!error&&posts?.length){host.innerHTML='';for(const p of posts){const article=document.createElement('article');article.className='update';const date=document.createElement('div');date.className='date';date.textContent=`${p.category} · ${new Date(p.published_at||p.created_at).toLocaleDateString('ru-RU')}`;const h=document.createElement('h3');h.textContent=p.title;const body=document.createElement('p');body.textContent=p.excerpt||p.body;article.append(date,h,body);if(p.image_path){const {data}=db.storage.from('donorg-media').getPublicUrl(p.image_path);const img=document.createElement('img');img.src=data.publicUrl;img.alt=p.title;img.loading='lazy';img.style='width:100%;height:auto;border-radius:8px;margin-top:12px';article.append(img)}host.append(article)}}
  }
  const {data:content}=await db.from('site_content').select('key,value');
  if(content){for(const item of content){const targets={about_heading:'#about h2',about_text:'#about .intro-copy',activity_intro:'#activity .intro-copy',hero_subtitle:'.hero-content > p'};const selector=targets[item.key];const el=selector?document.querySelector(selector):null;if(el&&item.value)el.textContent=item.value}}
}
