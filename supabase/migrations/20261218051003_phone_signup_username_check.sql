-- The phone-signup server function checks that a username is free before it uses up the person's code; it runs as
-- service_role, which the first grant left out, so every phone sign-up failed (found 2026-12-18).
grant execute on function public.username_available (text) to service_role;
