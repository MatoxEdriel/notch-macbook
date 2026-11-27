# Plan: Pomodoro y pausas saludables en NotchBar

Estado: **borrador para corregir**. No hay código todavía.

## Qué quieres

- Un método Pomodoro dentro de NotchBar.
- Avisos para tomar agua, levantarte y estirarte cuando llevas horas sentado.
- Ilustraciones en pixel art.
- Una botella que se va llenando durante el día y que muestre si la completaste o no.

## Qué dice la investigación

**Levantarse: cada 30 minutos, 5 minutos caminando.**

- Un [ensayo de 2023](https://sedentarybehaviour.org/2023/05/31/breaking-up-prolonged-sitting-to-improve-cardiometabolic-risk-dose-response-analysis-of-a-randomized-crossover-trial) comparó pausas cada 30 o 60 minutos, de 1 o 5 minutos. Solo "5 minutos cada 30" redujo de forma significativa la glucosa; según [Columbia](https://www.cuimc.columbia.edu/news/rx-prolonged-sitting-five-minute-stroll-every-half-hour), los picos tras comer bajaron un 58 %. Las cuatro opciones bajaron la presión arterial.
- Límite: fueron solo 11 personas de 40 a 69 años, en laboratorio. Es una buena guía, no una regla médica.
- La [Heart Foundation de Australia](https://www.heartfoundation.org.au/heart-health-education/sit-less-move-more) también aconseja cortar el tiempo sentado cada 30 minutos.

**Agua: meta propuesta de 8 vasos de 250 ml (2 L).**

- La referencia europea (EFSA) es de [2,5 L en hombres y 2,0 L en mujeres](https://pmc.ncbi.nlm.nih.gov/articles/PMC6520853), pero **incluye el agua de la comida**. Los 8 vasos son una meta práctica mía, no una cifra de EFSA. Se podrá cambiar.

**Pomodoro:** [25 minutos de trabajo y 5 de descanso](https://www.wikipedia.org/wiki/Pomodoro_timer); tras 4 rondas, un descanso largo de 15 a 30 minutos.

Un ciclo Pomodoro dura 30 minutos, así que sus descansos coinciden con la recomendación de levantarse.

## Cómo lo haría

### Opciones

| Opción | A favor | En contra |
|---|---|---|
| **A. Una pestaña "Bienestar"** (recomendada) | Todo junto, un solo icono nuevo | Hay poco alto para repartir |
| B. Dos pestañas: Pomodoro y Agua | Cada una más holgada | Dos iconos más en una cabecera llena |
| C. Solo notificaciones de macOS | Muy poco trabajo | Sin botella ni pixel art |

### La pestaña

```
┌──────────────────────────────────────────────────────┐
│  TRABAJO  ●●○○            ▄▄          L M M J V S D  │
│                          █  █         █ █ ▄ █ ▁ · ·  │
│    18:42                █    █                       │
│                         █≈≈≈≈█        5 / 8 vasos    │
│  [▶]  [⏭]  [↺]          █████         [+ vaso] [−]   │
└──────────────────────────────────────────────────────┘
```

- **Izquierda:** cuenta atrás, fase (trabajo o descanso), rondas, iniciar/pausar, saltar y reiniciar.
- **Centro:** la botella. Cada vaso sube el nivel; al llegar a la meta cambia de color y brilla.
- **Derecha:** los últimos 7 días, para ver cuáles completaste.

La cabecera ya está llena: sus 6 iconos ocupan justo el ancho disponible. Propongo **mover el engranaje de Configuración a la derecha**, junto a la hora.

### Los avisos

Con el notch cerrado, se despliega un aviso con un dibujo:

| Aviso | Cuándo | Dibujo | Texto |
|---|---|---|---|
| Moverte | cada 30 min en el computador | muñequito estirándose | "Levántate y estírate 5 min" |
| Agua | cada 60 min sin anotar un vaso | botella | "Toma agua" |
| Pomodoro | al cambiar de fase | tomate | "Descansa 5 min" / "A trabajar" |

- Al pasar el ratón se abre la pestaña, con los botones **Hecho** y **En 10 min**.
- El aviso se va solo a los 10 segundos y deja un punto en el icono de la pestaña.
- Si coinciden varios, sale uno solo que los junta.
- Con el Pomodoro en marcha, sus descansos reemplazan el aviso de moverte.
- Si no tocas teclado ni ratón durante 5 minutos, o bloqueas el Mac, cuenta como pausa y el contador vuelve a cero. Contra: ver un video largo sin tocar nada también contaría.

### Pixel art

Me parece buena idea: queda simpático, se lee bien en pequeño y no pesa.

- Se dibuja en código a partir de rejillas de caracteres, sin archivos de imagen. Así cambiar un píxel es cambiar una letra.
- Rejilla de 16×16 para los iconos y 16×24 para la botella.
- Paleta corta sobre fondo negro: azul (agua), rojo y verde (tomate), blanco y gris.
- Animación de 2 cuadros, solo mientras el dibujo está visible.

Primer boceto de la botella, a medio llenar:

```
....####....
....#..#....
...##..##...
..#......#..
..#......#..
..#~~~~~~#..
..#oooooo#..
..#oooooo#..
..#oooooo#..
..########..
```

### Configuración

- Activar o desactivar la pestaña Bienestar.
- Intervalo para moverte: 30 (por defecto), 45 o 60 minutos, o apagado.
- Intervalo de agua y meta de vasos.
- Duraciones del Pomodoro: 25 / 5 / 15 por defecto.

Estos ajustes irían dentro de la propia pestaña (un botón de opciones), porque en Configuración casi no queda alto.

### Por dentro

- Carpeta `Features/Wellness/` con Domain, Data y Presentation, como el resto.
- Historial diario en `wellness.json` con `JSONFileStore`. El día se reinicia a medianoche.
- El tiempo se calcula con la hora real y un solo temporizador para el siguiente evento, para mantener ~0 % de CPU en reposo.
- El aviso actual solo sirve para el portapapeles; hay que generalizarlo.
- Tests de la lógica: fases del Pomodoro, cambio de día, pausas por inactividad y coincidencia de avisos.

## Fases

1. Botella y registro de agua, con historial de 7 días.
2. Pomodoro.
3. Avisos de agua y de moverte, con detección de inactividad.
4. Pixel art final, animaciones, ajustes y README.

## No entra por ahora

- Sonidos.
- Sincronizar con el iPhone o Salud.
- Estadísticas de más de 7 días.
- Detectar con la cámara si estás sentado.

## Para que corrijas

1. ¿Una pestaña "Bienestar" (opción A)?
2. ¿Meta de 8 vasos de 250 ml, o tu botella es de otro tamaño?
3. ¿Los avisos silenciosos, o con sonido?
4. ¿El muñequito es una persona, o prefieres una mascota (gato, tomate con cara)?
