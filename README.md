# config-files

Mis configuraciones de Windows. Cada carpeta es una herramienta; la tabla dice dónde va cada archivo.

| Carpeta | Archivo | Destino |
|---|---|---|
| `powershell/` | `Microsoft.PowerShell_profile.ps1` | `$PROFILE` |
| `oh-my-posh/` | `illusi0n.omp.json`, `athanor.omp.json` | `~\.posh\themes\` |
| `fastfetch/` | `config.jsonc`, `ascii.txt`, `blackhole.mp4` | `~\.config\fastfetch\` |
| `windows-terminal/` | `settings.json` | `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\` |
| `wezterm/` | `.wezterm.lua` | `~\.wezterm.lua` (usa el splash de `athanor/`) |
| `athanor/` | Tema retro opcional (Srcery + IBM VGA + grabados) | Ver [athanor/README.md](athanor/README.md) |
| `etherm/` | `etherm.json`, `etherm.toml`, `designs/` | `~\.config\etherm\` |
| `vscode/` | `settings.json`, `keybindings.json` | `%APPDATA%\Code\User\` |
| `git/` | `.gitconfig` | `~\.gitconfig` (agregar `email` en `[user]`) |
| `git/` | `ignore` | `~\.config\git\ignore` |
| `bash/` | `.bashrc` | `~\.bashrc` (Git Bash) |
| `clang/` | `.clang-format` | `~\.clang-format` |
| `wsl/` | `.wslconfig` | `~\.wslconfig` |

## PowerShell

```pwsh
New-Item -Path $PROFILE -Type File -Force
Copy-Item powershell\Microsoft.PowerShell_profile.ps1 $PROFILE -Force
```

Cambiar en el perfil la ruta del theme y la del video según corresponda.

### PSReadLine

\*\* PredictionView solo para PowerShell 7

```pwsh
Install-Module PSReadLine -Force -AllowClobber
```

### Iconos

```pwsh
Install-Module -Name Terminal-Icons -Repository PSGallery
```

## Oh My Posh

```pwsh
New-Item -ItemType Directory -Force ~\.posh\themes
Copy-Item oh-my-posh\*.omp.json ~\.posh\themes\
```

El perfil usa `athanor` (paleta Srcery) en WezTerm, Windows Terminal y sesiones de OpenSSH, e `illusi0n` en VS Code.
`athanor` suma versión de Python y Node, código de error, duración del comando y hora a la derecha.

## Fastfetch + Anifetch

Source [here](https://github.com/Notenlish/anifetch)

```
winget install chafa ffmpeg fastfetch
```

```
pip install anifetch-cli
```

```pwsh
New-Item -ItemType Directory -Force ~\.config\fastfetch
Copy-Item fastfetch\* ~\.config\fastfetch\
```

La animacion no se ejecuta en la terminal integrada de VS Code ni en sesiones de OpenSSH.

## Windows Terminal

Copiar `windows-terminal/settings.json` a:

```
%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json
```

## Fonts

```pwsh
oh-my-posh font install Hack
```

Recomendadas:

- Hack mono
- Fira code mono
- Meslo
- Jetbrains

[more](https://www.nerdfonts.com/)

## VS Code

```pwsh
Copy-Item vscode\settings.json, vscode\keybindings.json $env:APPDATA\Code\User\
```

Las rutas de `settings.json` (pwsh, smear cursor, emulador de Android) apuntan a `C:\Users\Martin`.

## Etherm

```pwsh
New-Item -ItemType Directory -Force ~\.config\etherm
Copy-Item -Recurse etherm\* ~\.config\etherm\
```

`designs/` trae los diseños de portada (shader, imágenes y `design.json` de cada uno); el activo se elige en `cover.design`.

`campfire` es un cover online: con Etherm 0.23 o más y Settings → Online prendido, muestra a los amigos conectados; si no, una sola persona. Modelos CC0 de [Quaternius](https://quaternius.com) y [Poly Haven](https://polyhaven.com); letras de JetBrains Mono (OFL 1.1).
