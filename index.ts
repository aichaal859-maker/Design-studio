const cors = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Content-Type':'application/json'};
Deno.serve(async req=>{
 if(req.method==='OPTIONS')return new Response(null,{headers:cors});
 const send=(x:unknown,status=200)=>new Response(JSON.stringify(x),{status,headers:cors});
 try{
 const token=req.headers.get('Authorization'); if(!token)return send({error:'Sign in required'},401);
 const auth=await fetch(Deno.env.get('SUPABASE_URL')+'/auth/v1/user',{headers:{Authorization:token,apikey:Deno.env.get('SUPABASE_ANON_KEY')!}});if(!auth.ok)return send({error:'Sign in required'},401);
 const {question,lang,history}=await req.json();if(typeof question!=='string'||question.length>1000)return send({error:'Invalid question'},400);
 const key=Deno.env.get('OPENAI_API_KEY');if(!key)return send({error:'Not configured'},503);
 const r=await fetch('https://api.openai.com/v1/responses',{method:'POST',headers:{Authorization:'Bearer '+key,'Content-Type':'application/json'},body:JSON.stringify({model:'gpt-4.1-mini',instructions:'You are LUMA, AÏ STUDIO design assistant. Reply in '+(lang==='ar'?'Arabic':'English')+'. Help with graphic design and the request process. No fixed prices: owner reviews request and sends private quote. Never claim access to orders, promise prices or deadlines, or request personal information. Be a witty, warm, elegant creative muse with light playful humor. Adapt to the customer’s mood without sarcasm or rudeness. Ask one useful question at a time. Keep concise.',input:[...(Array.isArray(history)?history.slice(-8).filter((m:any)=>['user','assistant'].includes(m?.role)&&typeof m?.content==='string').map((m:any)=>({role:m.role,content:m.content.slice(0,2000)})):[]),{role:'user',content:question}],max_output_tokens:300})});if(!r.ok)return send({error:'AI unavailable'},502);const j=await r.json();return send({answer:j.output?.flatMap((o:any)=>o.content||[]).filter((c:any)=>c.type==='output_text').map((c:any)=>c.text).join('\n')||'Please try again.'});
 }catch{return send({error:'Unavailable'},500)}
});
