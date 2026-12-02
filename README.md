# Glyph para KDE Plasma 6

Port del rice **glyph-rice** (Hyprland + Quickshell, de Nebelung-cloud) a **KDE Plasma 6 puro**: negro, puntos blancos, un solo rojo.
Sin Quickshell, sin extensiones de terceros, sin paquetes que instalar. Todo es QML + APIs de Plasma/KDE, y lo que Plasma no trae
(reloj Doto, anillos, gatito, lanzador, menú de energía) está programado aquí, en código propio.

## Capturas

| Inicio (Home y Dock) | Login Configurate |
|---|---|
| ![Inicio](screenshots/home.png) | ![Login Configurate](screenshots/login-configurate.png) |

> Si un widget no carga, mira `journalctl --user -b | grep -i glyph` o ejecuta `plasmoidviewer -a org.glyph.home`
> y abre un issue con el error.

## Instalar (Plasma 6)

```sh
git clone https://github.com/TU_USUARIO/glyph-plasma.git
cd glyph-plasma
./install.sh                 # instala y aplica todo
```

Opciones: `--files-only` (solo copia archivos), `--no-layout` (no toca tus paneles), `--no-shortcuts`.
Antes de aplicar guarda copia de tu configuración en `~/.glyph-backup-<fecha>/`. Si algo no aparece, cierra sesión y entra de nuevo.
Desinstalar: `./uninstall.sh`.

## Qué trae

| Original (Quickshell) | En Plasma | Estado |
|---|---|---|
| Home: reloj Doto, fecha, saludo, bento | widget **Glyph Home** (calendario, CPU, RAM, gráfica de CPU, sistema, **gatito bailando** con el shader original) | hecho |
| Fondo: rejilla de puntos + esfera de semitono | plugin de fondo **Glyph** | hecho |
| Bar: marca, espacios, reloj, bandeja | panel flotante vertical de 64 px: **Glyph Launcher** (marca) + **Glyph Workspaces** (puntos) + **Glyph Clock** + bandeja propia dentro de **Glyph Quick** (teclado, wifi, bluetooth, sonido, avisos, batería, modo de energía) + **Glyph Power**. La bandeja nativa de KDE queda en un panel oculto (arriba a la derecha) solo para avisos y Klipper | hecho |
| Launcher (apps / run / windows / calc, recientes, A–Z) | **Glyph Launcher**, se abre con Meta | hecho |
| Power (palabras Doto + anillo de uptime) | **Glyph Power**, Meta+Esc | hecho |
| Tema oscuro/claro, fuentes | colores `Glyph` / `GlyphLight`, estilo de Plasma `glyph`, tema global, Doto + Space Grotesk + Space Mono | hecho |
| kitty, paleta ANSI | perfil y esquema de **Konsole** | hecho |
| Quick (ajustes rápidos: icono de Wi-Fi) | widget **Glyph Quick**, panel propio a la izquierda junto a la barra, Meta+A (Wi-Fi, Bluetooth, mosaicos, volumen, brillo, perfil de energía, modo juego, reproductor, notificaciones). Iconos Nerd Font del original; contraseña de wifi dentro del panel; ajustes de vpn, grabación y night light; volumen/brillo en vivo. Backend en `contents/code/quick.sh`; faltan: auriculares Nothing | hecho |
| Dock | widget **Glyph Dock**: dock vertical en el borde derecho, con apps abiertas y fijadas (clic derecho = fijar/quitar, arrastrar = reordenar). Solo se esconde con una ventana activa a pantalla completa | hecho |
| Login Configurate | app **Login Configurate** (menú de aplicaciones o `login-configurate`): estilo 1/2, fondo, puntos, rejilla y esfera del inicio de sesión (SDDM) y de la pantalla de bloqueo, con vista previa y un solo botón *Aplicar cambios* | hecho |
| Clip | widget **Glyph Clip** (Meta+V): búsqueda, filtros ALL/TEXT/LINKS/CODE, lista numerada, vista previa y colores. Datos de Klipper (no guarda imágenes ni anclados) | hecho |
| Shot | widget **Glyph Shot** (Meta+Print): barra REGION/WINDOW/SCREEN/RECORD/TIMER; captura con Spectacle | hecho |
| Avisos nuevos | widget **Glyph Island**: tarjetas arriba al centro, como la isla del original (caen en pastilla, se expanden, 4 s, el ratón encima las mantiene). Sustituye al aviso emergente de Plasma, que va fuera de la bandeja oculta | hecho |
| Walls | widget **Glyph Walls** (Meta+Z): la pantalla es la vista previa, cinta de miniaturas en puntos, aspectos dots/vivid/mono/color, tamaño de punto y luz. Lee `~/Wallpapers` (se crea sola) y cambia el fondo Glyph con la ola | hecho |
| Charms (emojis), Cal | se usan las piezas nativas de KDE (selector de emojis, calendario del reloj) con el tema Glyph | nativo |
| Home: clima, reproductor, auriculares, notificaciones | — | pendiente |
| Deck (panel de abajo: reloj y luz del día, clima de 5 días, CPU/RAM/GPU, red, reproductor) | widget **Glyph Deck**: sale al acercar el ratón al borde de abajo o con Meta+Space; sensores y red solo corren con el panel abierto | hecho |
| Prefs, Glyph (bordes OSD), Walls, Buds | — | pendiente |
| Lock, bordes redondeados de ventanas | KWin no redondea ventanas; la pantalla de bloqueo usa el tema pero no el diseño propio | no posible / pendiente |
| VPN (Clash Verge), Telegram, Spotify, Hyprland (gaps, grupos, gestos) | no aplican en Plasma | descartado |

## Atajos

Se conservan los originales salvo cuando KDE ya los usa. `glyph-shortcuts list` muestra la tabla completa. Cambios:

| Acción | Antes | Ahora | Motivo |
|---|---|---|---|
| Cerrar ventana | Super+Q | Meta+Shift+Q (y Alt+F4) | Meta+Q es actividades |
| Navegador | Super+W | Meta+B | Meta+W es Vista general |
| Terminal | Super+T | Meta+Return (y Ctrl+Alt+T) | Meta+T es mosaicos |
| Escritorio 1..6 | Super+1..6 | Meta+Ctrl+1..6 | Meta+1..9 activa apps del panel de tareas |

Iguales: Meta (lanzador), Meta+E, Meta+F, Meta+V, Meta+., Meta+L, Meta+A, Meta+I, Meta+Esc, Print, Meta+Shift+S, Alt+Tab,
Meta+Alt+1..6 (mover ventana), Meta+Ctrl+←/→. Meta+arrastrar mueve (izq.) y redimensiona (der.).
Los atajos de KDE no se tocan. Verifícalos con tu versión en Ajustes del sistema → Atajos.

## Mantenimiento y Plasma 7

Todo el código usa solo módulos de KDE: `org.kde.plasma.plasmoid`, `org.kde.kirigami`, `org.kde.taskmanager`,
`org.kde.ksysguard.sensors`, `org.kde.plasma.plasma5support` (motor `executable`) y `org.kde.kcmutils`. Si Plasma 7 renombra alguno, el cambio
se limita a la línea `import` de ese archivo. Los colores salen del esquema de Plasma, así que claro/oscuro se cambia en Ajustes (Glyph / GlyphLight).
Idioma: textos en inglés como el original; en la configuración de Glyph Home hay opción de español.

## Créditos y licencia

El diseño, la paleta, los shaders (`dots.frag.qsb`, `wall.frag.qsb`), el gif del gatito y las fuentes son de
[Nebelung-cloud/glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (GPL-3.0; fuentes OFL). Este port conserva GPL-3.0. Proyecto de fans, sin relación con Nothing.
