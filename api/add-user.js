import {createClient} from '@supabase/supabase-js';
export default async function handler(req,res){
 res.setHeader('Cache-Control','no-store');
 if(req.method!=='POST')return res.status(405).json({error:'Method not allowed'});
 const url=process.env.VITE_SUPABASE_URL, secret=process.env.SUPABASE_SERVICE_ROLE_KEY;
 if(!url||!secret)return res.status(503).json({error:'Server user management is not configured.'});
 const token=(req.headers.authorization||'').match(/^Bearer (\S+)$/i)?.[1];
 if(!token)return res.status(401).json({error:'Sign in again.'});
 const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:auth,error:authError}=await admin.auth.getUser(token);
 if(authError||!auth?.user)return res.status(401).json({error:'Sign in again.'});
 const {data:member,error:memberError}=await admin.from('members').select('is_admin').eq('user_id',auth.user.id).maybeSingle();
 if(memberError){console.error('Member lookup failed',memberError.code,memberError.message);return res.status(500).json({error:'Administrator lookup failed ('+(memberError.code||'database error')+'). Check server database permissions.'});}
 if(!member?.is_admin)return res.status(403).json({error:'Administrator access required. No administrator membership found by server.'});
 const {name,email,password}=req.body||{};
 if(typeof name!=='string'||!name.trim()||name.length>100||typeof email!=='string'||email.length>254||!email.includes('@')||typeof password!=='string'||password.length<12||password.length>72)return res.status(400).json({error:'Enter a name, valid email and password of 12–72 characters.'});
 const {data,error}=await admin.auth.admin.createUser({email:email.trim(),password,email_confirm:true});
 if(error||!data?.user)return res.status(400).json({error:error?.message||'Could not create account.'});
 const {error:insertError}=await admin.from('members').insert({user_id:data.user.id,display_name:name.trim(),is_admin:false});
 if(insertError){console.error('Membership insert failed',insertError.code,insertError.message);const rollback=await admin.auth.admin.deleteUser(data.user.id);return res.status(500).json({error:rollback.error?'Membership failed; check Authentication for an unapproved account.':'Membership failed; account creation reversed.'});}
 return res.status(201).json({message:'User added.',user_id:data.user.id,display_name:name.trim()});
}
