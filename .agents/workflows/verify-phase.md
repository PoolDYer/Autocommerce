# Verificar una fase

1. Lee el plan aprobado y sus criterios de aceptación.
2. Revisa git status, git diff y archivos modificados.
3. Comprueba que no existan claves, datos reales o cambios no solicitados.
4. Ejecuta formatter y análisis estático.
5. Ejecuta pruebas unitarias, widget, integración y backend pertinentes.
6. Si cambió SQL, prueba migraciones desde cero solo en local y pruebas RLS.
7. Si cambió una integración, prueba el adaptador fake y sandbox cuando existan credenciales y autorización.
8. Prueba los fallos previstos y los permisos de negocio.
9. Registra comandos, resultados, archivos, limitaciones y bloqueos.
10. Actualiza documentación e indica el commit sugerido.
11. Detente para revisión humana; no publiques ni despliegues.
