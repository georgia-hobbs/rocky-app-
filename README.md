# Rocky
Private household diary (public source code). Vite + Supabase.
1. Run supabase/schema.sql in SQL Editor.
2. Disable public signups in Authentication settings. Create confirmed email/password users in Authentication > Users.
3. Add each user's UUID and display name to public.members using Table Editor or the SQL example in schema.sql. Only these users can access records.
4. Vercel: VITE_SUPABASE_URL and VITE_SUPABASE_PUBLISHABLE_KEY. Use Vite, npm run build, dist. Never use service role keys.
5. Test login and logging on both phones, then Safari > Add to Home Screen.
This initial build requires internet. History is limited to latest 2000 records. All approved household members can edit/delete shared activities. No push reminders or offline queue yet.
