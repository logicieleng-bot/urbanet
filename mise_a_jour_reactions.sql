-- À exécuter une fois dans Supabase (SQL Editor).
-- Permet à un utilisateur d'« aimer » (ou ne pas aimer) ET d'« insister » sur le même signalement.
-- Avant : une seule réaction par (signalement, utilisateur). Après : une par (signalement, utilisateur, type).
alter table reactions drop constraint reactions_pkey;
alter table reactions add primary key (signalement_id, user_id, type);
