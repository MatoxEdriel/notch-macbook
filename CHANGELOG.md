# Changelog

Todos los cambios notables de NotchBar se documentan aquí.

## [Novedad] - 2026-11-27 (bienestar)

### Añadido
- Pestaña **Bienestar** (icono de gota), que se puede desactivar en Configuración.
- **Pomodoro:** 25 minutos de trabajo y 5 de descanso; tras 4 rondas, descanso largo de 15.
- **Agua:** botella en pixel art que se llena con cada vaso (meta: 8) e historial de los últimos 7 días.
- **Avisos sin sonido:** levantarte y estirarte cada 30 minutos y tomar agua cada 60, con botones **Hecho** y **En 10 min**. Cinco minutos sin usar el Mac cuentan como pausa; con el Pomodoro en marcha, sus descansos reemplazan el aviso de moverte.
- Opciones para cambiar intervalos, meta de vasos y duraciones.

### Cambiado
- El engranaje de **Configuración** pasa a la derecha, junto a la hora.

### Interno
- Nueva feature `Features/Wellness/`; el aviso bajo el notch ya no es solo del portapapeles. 17 tests nuevos (63 en total).

## [Mejora] - 2026-11-27 (memoria)

### Rendimiento
- Las consultas a Music, Spotify y los navegadores se hacen en un **proceso aparte** (`osascript`) que se cierra al terminar. El motor de AppleScript ya no se queda cargado dentro de NotchBar.
- Memoria total de **29 MB a 26 MB** (memoria interna de 21 MB a 16 MB).
- Si un reproductor se cuelga al responder, NotchBar ya no se bloquea: cada consulta se corta a los 5 s.
- Contrapartida: cada consulta tarda entre 0,2 y 0,4 s (antes era casi instantánea). Solo ocurre cuando un reproductor avisa de un cambio o con la pestaña Música abierta.

### Interno
- Las respuestas de AppleScript se leen como texto; 6 tests nuevos para ese formato (46 en total).

## [Mejora] - 2026-11-27

### Añadido
- **Notch extendido** en Configuración (icono de pantalla): quita o vuelve a mostrar la isla en las pantallas externas. La pantalla principal siempre conserva su notch para poder reactivarla.

### Rendimiento
- **Consumo en reposo casi nulo:** con el notch cerrado la CPU baja de 0,3–0,7 % a **0,0 %** y la memoria de 43 MB a **29 MB**.
- Music y Spotify ya no se consultan periódicamente: se actualizan solo cuando ellos avisan de un cambio, y solo se consulta la app que avisó.
- YouTube solo se consulta con el notch abierto en la pestaña Música; con el notch cerrado no se pregunta nada a los navegadores.
- Docker solo se consulta con su pestaña abierta.
- Con la pantalla apagada, el Mac bloqueado o al cambiar de usuario, NotchBar se oculta y pausa el portapapeles; todo vuelve al regresar.

### Interno
- **Arquitectura limpia por features:** el código se organiza en `App/`, `Core/` (Notch, UI, Settings, Power, Persistence) y `Features/` (Music, Clipboard, Docker, Notes, Calculator, Settings), cada una con capas Domain, Data y Presentation.
- Los datos externos (AppleScript, Docker, disco) quedan detrás de contratos (`PlayerRepository`, `DockerRepository`, `NotesRepository`, `CalcHistoryRepository`); notas y calculadora comparten un `JSONFileStore`.
- Tests organizados igual que el código: 40 tests en total.

## [Novedad] - 2026-11-27

### Añadido
- **Varias pantallas:** NotchBar aparece en todas las pantallas conectadas. En la del Mac sigue siendo el notch; en las pantallas externas (o sin notch) aparece una **isla flotante**: una cápsula de vidrio translúcido justo debajo de la barra de menús.
  - Con música sonando, la isla se ensancha y muestra la carátula, el título de la canción y las barras animadas.
  - Al pasar el ratón se abre con las mismas pestañas; sin cámara en medio, aprovechan todo el ancho.
  - Música, portapapeles, notas y calculadora se comparten entre pantallas. El aviso al copiar aparece en todas.
  - Al conectar o desconectar una pantalla, NotchBar se reorganiza solo.

### Interno
- Tests de geometría del notch y de la isla.

## [Novedad] - 2026-11-26

### Añadido
- **Configuración (⚙):** nuevo botón junto a las pestañas para activar o apagar cada sección: Música, Portapapeles, Docker, Notas y Calculadora. Al apagar una sección desaparece su pestaña (con animación) y deja de trabajar en segundo plano. La elección se guarda.
- **Notas:** escribe una nota y pulsa Enter para añadirla; cada nota se puede borrar. Se guardan entre sesiones.
- **Calculadora para gastos:** escribe `120 + 45 × 2` y cada signo aparece como una pastilla naranja; el total se actualiza a la derecha con animación mientras escribes. Puedes encadenar todos los números que quieras.
  - Enter guarda la cuenta en el historial (clic para copiar el resultado, clic derecho para quitarla); Esc la borra.
  - `%` funciona como en una calculadora normal: `120 − 15%` = 102.
  - Acepta `x`, `×`, `÷` y la coma como decimal.

### Cambiado
- La fila superior del notch abierto se ajusta al tamaño real del notch de cada Mac, para que ninguna pestaña quede bajo la cámara. El notch abierto es algo más ancho para que quepan todas.
- El botón "Borrar" del portapapeles ahora es un icono de papelera junto a la fecha.
- Limpieza de comentarios en el código.

### Corregido
- No se podía escribir en la calculadora.
- La calculadora duplicaba los números al escribir o borrar después de un signo.

### Interno
- Tests de la calculadora (`Tests/NotchBarTests`).

## [Novedad] - 2026-11-25

### Añadido
- **Videos de YouTube:** el notch reconoce videos de YouTube abiertos en **Safari, Chrome, Arc, Brave o Edge**. Muestra el título, el canal y la miniatura (que también tiñe el fondo), con barra de progreso.
- Controles para YouTube: reproducir/pausa, saltar arrastrando la barra, **siguiente** (pasa al próximo video) y **anterior** (vuelve al inicio del video).
- Si hay varias pestañas de YouTube, se muestra la que está sonando.

### Requisitos
- Hay que activar una vez por navegador **"Permitir JavaScript desde Apple Events"** (en Chrome, Arc, Brave y Edge: menú Ver → Desarrollador; en Safari: menú Desarrollo). Los pasos están en el README.

### Limitaciones
- Otros sitios (Netflix, Twitch…) y Firefox no se reconocen.

## [Novedad] - 2026-11-06

### Añadido
- **Pestaña de Docker (solo visual):** ahora puedes ver qué contenedores están corriendo directamente en el notch. Muestra la imagen (p. ej. `mongo:8.0`), el nombre y el estado de cada contenedor.
- Ballena de Docker en **pixel art**, fiel al logo oficial, con degradado azul. Se apaga a gris cuando no hay contenedores activos o Docker no está en ejecución.
- Fondo del notch con un degradado azul Docker suave en esa pestaña.
- Solo lectura: no se pueden iniciar ni detener contenedores desde el notch.

### Rendimiento
- Docker solo se consulta mientras el notch está abierto (una consulta cada 4 s); con el notch cerrado no se lanza ningún proceso.
