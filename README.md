# Glyph para KDE Plasma 6

Port del rice [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (Hyprland + Quickshell) a **KDE Plasma 6**: fondo negro, puntos blancos y un solo rojo.

No usa Quickshell ni extensiones de terceros. Todo es QML y las APIs de Plasma/KDE: reloj Doto, anillos, lanzador, dock, panel de ajustes rápidos, notificaciones, menú de energía, pantalla de bloqueo y pantalla de inicio de sesión.

## Capturas

| Inicio y Dock | Login Configurate |
|---|---|
| ![Inicio](screenshots/home.png) | ![Login Configurate](screenshots/login-configurate.png) |

## Instalación

```sh
git clone https://github.com/TU_USUARIO/glyph-plasma.git
cd glyph-plasma
./install.sh
```

El instalador copia todo a `~/.local`, guarda una copia de tu configuración en `~/.glyph-backup-<fecha>/` y aplica el tema, los atajos, el panel y la pantalla de inicio. Si algo no aparece, cierra sesión y vuelve a entrar.

Requisitos:

- Plasma 6.
- `kwriteconfig6` y `qdbus6` (vienen con KDE).
- `sudo`: solo para el tema de inicio de sesión (SDDM), la pantalla de bloqueo y las dependencias. Sin sudo se omiten.
- Qt 6 declarative (`qml6`) para el aviso de volumen. Para compilar el aviso sobre juegos a pantalla completa hacen falta además `cmake`, `g++` y `layer-shell-qt`. El instalador los pide con pacman, apt, dnf o zypper si faltan.
- Opcionales según el widget: `nmcli`, `bluetoothctl`, `wpctl`/`pactl`, `brightnessctl`, `powerprofilesctl`, Spectacle y Klipper.

### Opciones

| Opción | Qué hace |
|---|---|
| `--files-only` | Solo copia los archivos, no toca tu configuración ni tus paneles |
| `--no-layout` | Aplica todo menos el panel y el escritorio |
| `--no-shortcuts` | Aplica todo menos los atajos |
| `--no-sddm` | No instala el tema de inicio de sesión |
| `--no-deps` | No instala dependencias |
| `--icons` | Descarga Papirus si no está instalado |
| `--update` | Tras copiar una actualización: reinstala archivos, script de KWin, atajos y reinicia plasmashell |
| `--remove-sddm` | Quita el tema de inicio de sesión |
| `--restore-lock` | Restaura la pantalla de bloqueo original de Plasma |
| `--restore-osd` | Restaura el aviso de volumen original de Plasma |

### Desinstalar

```sh
./uninstall.sh
```

Devuelve Breeze como decoración y tema, y deja tu copia de seguridad en `~/.glyph-backup-<fecha>/`.

## Qué incluye

| Componente | Descripción |
|---|---|
| **Glyph Home** | Pantalla de inicio: reloj Doto, saludo, calendario, CPU, RAM, gráfica y gatito animado |
| **Glyph Wallpaper** | Fondo con rejilla de puntos y esfera de semitono |
| **Glyph Launcher** | Lanzador con apps, ejecutar, ventanas y calculadora. Se abre con `Meta` |
| **Glyph Workspaces** | Escritorios virtuales como puntos |
| **Glyph Clock** | Reloj vertical para el panel, con calendario |
| **Glyph Quick** | Ajustes rápidos: Wi-Fi, Bluetooth, volumen, brillo, perfil de energía, reproductor y notificaciones. `Meta+A` |
| **Glyph Dock** | Dock vertical en el borde derecho con apps abiertas y fijadas |
| **Glyph Deck** | Panel inferior con reloj, clima de 5 días, CPU/RAM/GPU, red y reproductor. `Meta+Space` |
| **Glyph Island** | Notificaciones como tarjetas arriba al centro |
| **Glyph Clip** | Historial del portapapeles de Klipper con búsqueda y filtros. `Meta+V` |
| **Glyph Shot** | Barra de capturas: región, ventana, pantalla, grabación y temporizador. `Meta+Print` |
| **Glyph Walls** | Selector de fondos con vista previa. Lee `~/Wallpapers`. `Meta+Z` |
| **Glyph Power** | Menú de energía a pantalla completa. `Meta+Esc` |
| **Login Configurate** | App para cambiar el estilo y el fondo del inicio de sesión y del bloqueo |
| **Bloqueo y SDDM** | Pantalla de bloqueo y tema de inicio de sesión Glyph, con dos estilos |
| **Aviso de volumen** | Aviso horizontal abajo, que también se ve sobre juegos a pantalla completa |
| **Temas** | Colores `Glyph` y `GlyphLight`, estilo de Plasma, decoración de ventanas, Konsole, iconos Papirus-Dark y fuentes Doto, Space Grotesk y Space Mono |

### Dock

Muestra las apps abiertas y las fijadas. Clic derecho en un icono fija o quita, arrastrar reordena y clic medio cierra. Los fijados se guardan en `~/.config/glyph-dock-pins` y sobreviven a las actualizaciones. Con algo abierto o fijado se ve una tira fina de puntos; al acercar el ratón al borde se abre completo. Solo se esconde cuando la ventana activa está en pantalla completa.

### Login Configurate

Se abre desde el menú de aplicaciones o con `login-configurate`. Permite elegir el estilo (1 o 2), el fondo, los puntos, la rejilla y la esfera, con vista previa en vivo. Un solo botón, **Aplicar cambios**, actualiza el inicio de sesión (SDDM) y la pantalla de bloqueo con una sola contraseña de administrador. Si la interfaz moderna no arranca, abre una versión clásica con `kdialog`.

## Atajos

Se conservan los del original salvo cuando KDE ya los usa. La tabla completa sale con `glyph-shortcuts list`.

| Acción | Atajo |
|---|---|
| Lanzador | `Meta` |
| Cerrar ventana | `Meta+Shift+Q` o `Alt+F4` |
| Navegador | `Meta+B` |
| Terminal | `Meta+Return` o `Ctrl+Alt+T` |
| Archivos | `Meta+E` |
| Pantalla completa | `Meta+F` |
| Ir al escritorio 1 a 6 | `Meta+Ctrl+1..6` |
| Mover ventana al escritorio 1 a 6 | `Meta+Alt+1..6` |
| Ajustes rápidos | `Meta+A` |
| Portapapeles | `Meta+V` |
| Capturas | `Meta+Print` |
| Fondos | `Meta+Z` |
| Deck | `Meta+Space` |
| Menú de energía | `Meta+Esc` |
| Bloquear | `Meta+L` |
| Mover / redimensionar con el ratón | `Meta` + arrastrar (izquierdo mueve, derecho redimensiona) |

## Solución de problemas

- `glyph-doctor`: muestra la versión de Plasma y Qt, qué paquetes de Glyph están instalados y los errores recientes del registro.
- `bash bin/glyph-fix`: reactiva el tema global, reinicia plasmashell y KWin y lanza un aviso de prueba.
- `bash bin/glyph-lock`: prueba la pantalla de bloqueo sin bloquear la sesión. Con `real` bloquea de verdad.
- `plasmoidviewer -a org.glyph.home`: abre un widget suelto para ver sus errores.
- `journalctl --user -b | grep -i glyph`: errores de la sesión.

## Estructura

```
bin/        scripts: atajos, bloqueo, aviso de volumen, Login Configurate, diagnóstico
share/      widgets, fondo, temas, scripts de KWin, tema SDDM, fuentes e iconos
tools/      generadores del tema de Plasma y de la decoración de ventanas
install.sh  instalador
uninstall.sh
```

Los iconos Papirus-Dark van comprimidos en `share/icons/Papirus-Dark.tar.xz` y el instalador los extrae en `~/.local/share/icons`.

## Limitaciones

- KWin no redondea las esquinas de las ventanas.
- Lo propio de Hyprland (gaps, grupos, gestos) y las integraciones con VPN, Telegram y Spotify no aplican en Plasma.
- Los emojis y el calendario usan las piezas nativas de KDE con el tema Glyph.

## Créditos y licencia

El diseño, la paleta, los shaders (`dots.frag.qsb`, `wall.frag.qsb`), el gif del gatito y las fuentes son de [Nebelung-cloud/glyph-rice](https://github.com/Nebelung-cloud/glyph-rice). Los iconos son [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme).

Este port se distribuye bajo GPL-3.0 (fuentes bajo OFL). Proyecto de fans, sin relación con Nothing.
