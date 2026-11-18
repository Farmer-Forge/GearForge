# GearForge creates nothing in `public`

GearForge shares one hosted Supabase project with Campsites, and later with other Farmer-Forge outdoor apps. Campsites still lives in `public`, and its names keep changing. So every GearForge object goes in the `gear` schema, and GearForge's migrations create nothing in `public`, which a Verify check enforces. The only `public` object GearForge uses is ForgeDB's shared `public.profile`. Name clashes between apps are then only possible in `public` and `forge`, and the planner re-checks those before every hosted `db push`.
