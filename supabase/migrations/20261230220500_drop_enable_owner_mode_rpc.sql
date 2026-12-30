-- Remove the unused enable_owner_mode RPC since account role switching
-- has been removed from the mobile app.

drop function if exists public.enable_owner_mode();
