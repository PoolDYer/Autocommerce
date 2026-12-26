# Inbly

Asistente comercial para pequeños negocios. El cliente Android se ejecuta en modo de demostración local por defecto.

## Identidad visual

- La firma vectorial de [Inbly](lib/shared/widgets/inbly_logo.dart) se trazó a partir de la imagen de referencia. Incluye el símbolo individual, la firma horizontal y variantes para fondos oscuros y el icono monocromático.
- [Los temas](lib/core/theme/app_theme.dart) combinan petróleo, verde y menta. El menú de apariencia permite elegir Sistema, Claro u Oscuro. La elección se guarda en el dispositivo.
- Android selecciona la imagen nativa de arranque según el sistema. Flutter respeta la preferencia guardada al mostrar la firma y omite la transición si se ha reducido el movimiento.
- El paquete Dart `inbly` y el identificador Android `pe.inbly.app` están alineados a la marca **Inbly**.

## Desarrollo

Desde este directorio, ejecuta `flutter pub get`, `flutter analyze` y `flutter test`. Usa `flutter run` para iniciar la demo. Si cambia el símbolo, regenera los recursos Android con `flutter test tool/render_inbly_icons.dart` y revisa los PNG antes de publicar.
