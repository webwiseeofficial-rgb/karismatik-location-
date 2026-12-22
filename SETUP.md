# Mise en route Supabase (10 minutes)

1. Créez un projet sur supabase.com.
2. **SQL Editor** : collez le contenu de `supabase/schema.sql` puis **Run** (tables, sécurité, photos, statistiques, vos 4 voitures).
3. **Authentication > Users > Add user** : créez votre compte admin (e-mail + mot de passe).
4. **Authentication > Sign In / Providers** : désactivez « Allow new users to sign up » (seul votre compte peut entrer).
5. **Project Settings > API** : copiez « Project URL » et la clé « anon public » dans `config.js`.
6. Redéployez sur Vercel. Le tableau de bord est sur `votre-site.vercel.app/admin`.

Sécurité : la clé « anon » est publique par conception, les règles RLS du fichier SQL protègent les données. Ne mettez jamais la clé « service_role » dans le site.
Statistiques : anonymes (identifiant aléatoire dans le navigateur), visites, clics WhatsApp et appels.
