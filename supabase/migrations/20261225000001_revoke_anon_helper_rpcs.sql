-- Revocar ejecución anónima de helpers SECURITY DEFINER usados en políticas RLS
-- (resuelve lint 0028_anon_security_definer_function_executable de Supabase Advisors).

REVOKE ALL ON FUNCTION public.is_active_member(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_active_member(uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.is_business_owner(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_business_owner(uuid) TO authenticated, service_role;
