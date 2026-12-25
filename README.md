# Familia Cerca v1.7 💙 CONECTADA

App familiar privada de Héctor Valencia (Tampico · Madero · Altamira): mapa familiar con permiso de cada quien, SOS gigante, radio tipo walkie-talkie, chat, viaje seguro, lugares seguros, «Estoy bien», «Ven por mí», Modo Crisis, Ojo del Golfo (clima y satélites públicos con crédito) y modo fácil con botones enormes.

## Conectada de verdad (v1.7)
- Servidor Supabase ya existente de Héctor (proyecto compartido), tablas `familia_*` con seguridad por filas (RLS). La llave en la app es pública por diseño; la seguridad la ponen el código de invitación, la aprobación del administrador y las políticas del servidor. Nunca llaves secretas en la app.
- Entrada sin correo (sesión anónima persistente en cada celular).
- Crear círculo: se guarda en el servidor con su código `FC-XXXXXX`; Héctor queda administrador aprobado.
- Unirse con código: queda **pendiente** hasta que el administrador lo apruebe en su panel (con su PIN). Nadie entra sin código + aprobación.
- Ubicación real entre teléfonos aprobados según lo que cada quien elija: siempre / solo en viaje / pausa. **En pausa no se envía ubicación nueva**, ni siquiera al administrador; se ve la última ubicación conocida con su hora y precisión honesta. Por defecto, ubicación aproximada por colonia; exacta solo en viaje, SOS o si la persona lo autoriza.
- Chat y alertas reales en tiempo real: SOS, Estoy bien, Ven por mí, Ya llegué y viaje seguro, con sonido y vibración.
- Radio real: audios de hasta 60 segundos viajan a la familia por el servidor; el canal 🆘 Emergencia se escucha solo si así lo dejas.
- Código de invitación copiable y renovable desde el panel del administrador (el anterior deja de servir).
- Si no hay internet o el servidor no responde, la app sigue funcionando en modo local en ese celular y avisa clarito; se reconecta sola al volver la señal.

## Sigue local / demostración (etiquetado en la app)
- Familiares de ejemplo (Mamá, Papá, Sandra, Abuela) solo mientras no haya familia real conectada; al conectarse la familia de verdad, desaparecen de lista y mapa.
- Llamadas y videollamadas grupales: siguiente fase.
- Avisos con la app cerrada (push): siguiente fase.
- Cadena Familiar sin internet: meta a probar en teléfonos reales; hoy el respaldo es SMS/911 y el plan de crisis local.
- Mascotas, cumpleaños, lugares seguros, tarjeta de emergencia y respaldo: en cada celular.

## Privacidad, en palabras claras
Nada de rastreo escondido, nunca. Cada quien acepta entrar, elige si comparte y puede pausar en un toque o salir del círculo. Sin internet, ubicación o celular apagado: última ubicación conocida con su hora, jamás un punto inventado.

## Para publicar (otro paso, con aprobación de Héctor)
1. Ejecutar `servidor/familia-schema.sql` completo en el proyecto Supabase existente (incluye la función `familia_buscar_circulo` y protecciones v1.7) y activar **Anonymous sign-ins** en Authentication > Providers.
2. Subir el paquete `familia-cerca-repo/` a GitHub Pages (workflow incluido).
3. Héctor comparte el enlace y su código solo con su familia, y aprueba a cada quien.

Sin intro ni nombre precargado: cada familiar entra con su propio nombre. © 2026 Familia Cerca. Datos de terceros con licencia y crédito en `FUENTES.md`.
