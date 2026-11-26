# Reconocer videos de YouTube en NotchBar — diseño corto

**Intención:** que el notch muestre y controle videos de YouTube igual que hoy con Music y Spotify.

**Objetivos:** título, canal, miniatura (y color), progreso; play/pausa, seek, siguiente (botón next de YouTube), anterior (reinicia el video). Navegadores: Safari, Chrome, Arc, Brave, Edge.

**No objetivos:** otros sitios (Netflix, Twitch), Firefox (sin AppleScript).

**Enfoques considerados:**
1. AppleScript + JavaScript en la pestaña del navegador — **elegido**: estable, encaja con el `ScriptRunner` existente. Requiere activar "Permitir JavaScript desde Apple Events" una vez.
2. MediaRemote (framework privado) — descartado por ahora: bloqueado desde macOS 15.4, solo funciona con trucos frágiles.

**Diseño:** nuevos casos en `PlayerSource` para cada navegador; el script recorre pestañas de `youtube.com/watch`, ejecuta JS que lee el `<video>` y devuelve estado; la pestaña que reproduce gana. Comandos (play/pausa/seek/next/prev) se envían como JS a esa pestaña. Miniatura desde `i.ytimg.com/vi/<id>/hqdefault.jpg`. Sondeo por timer (los navegadores no emiten notificaciones). README e `Info.plist` actualizados.
