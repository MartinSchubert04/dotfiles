# --- Encoding UTF-8 ---
# Fijar InputEncoding y OutputEncoding ya pone la consola en la pagina de codigos 65001 (lo mismo que
# `chcp 65001`, sin lanzar chcp.com, que costaba ~20-70 ms en cada arranque).
try {
    [Console]::InputEncoding  = [System.Text.Encoding]::UTF8
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
} catch {}

# Arranque rapido: en este perfil se usa .NET en vez de cmdlets donde da lo mismo (Get-Content y compania
# cuestan ~40 ms la primera vez que se llaman en cada sesion; [IO.File] menos de 5).
# La primera linea de un archivo de ~\.config\athanor, o nada si no existe.
function Read-AthanorSetting([string]$Path) {
    try { if ([IO.File]::Exists($Path)) { $lines = [IO.File]::ReadAllLines($Path); if ($lines.Count) { $lines[0] } } } catch {}
}

# Sin terminal (scp, `ssh host comando`, salida a un pipe) no se limpia la pantalla ni se muestra el saludo:
# Clear-Host falla sin consola y el saludo ensuciaria la salida del comando.
$interactive = -not [Console]::IsOutputRedirected
# Etherm (TERM_PROGRAM=Etherm) ya dibujo el splash antes de abrir la shell: limpiar lo borraria.
$etherm = $env:TERM_PROGRAM -eq 'Etherm'
if ($interactive -and -not $etherm) { Clear-Host }

# --- Oh My Posh ---
# El tema elegido con `theme` se guarda en ~\.config\athanor\theme (athanor o illusi0n) y, para athanor,
# la paleta en ~\.config\athanor\palette (srcery, umber, vellum, orpiment o cinnabar; ver palettes.json).
# athanor aplica en WezTerm, Windows Terminal y sesiones de OpenSSH; VS Code sigue siempre con illusi0n.
# Set-ShellTheme aplica prompt y colores de PSReadLine segun el tema guardado y devuelve si es athanor.
# Con -Defer deja `oh-my-posh init` corriendo y vuelve enseguida: al arrancar, el exe (~0,1 s, casi 1 s la
# primera vez despues de prender la PC) trabaja mientras se dibuja el saludo, y Complete-ShellTheme lo termina.
function Set-ShellTheme([switch]$Defer) {
    $name = Read-AthanorSetting "$HOME\.config\athanor\theme"
    if (-not $name) { $name = 'athanor' }
    $isAthanor = $name -eq 'athanor' -and $env:TERM_PROGRAM -ne 'vscode' -and ($env:TERM_PROGRAM -eq 'WezTerm' -or $env:TERM_PROGRAM -eq 'Ethereon' -or $env:TERM_PROGRAM -eq 'Ether' -or $env:TERM_PROGRAM -eq 'Etherm' -or $env:WT_SESSION -or $env:SSH_CONNECTION)

    $palette = Read-AthanorSetting "$HOME\.config\athanor\palette"
    if (-not $palette) { $palette = 'srcery' }
    $env:ATHANOR_PALETTE = $palette   # athanor.omp.json elige con esto su paleta

    $poshTheme = if ($isAthanor) { 'athanor' } else { 'illusi0n' }
    $config = "C:\Users\Martin\.posh\themes\$poshTheme.omp.json"
    $init = $null
    # En Etherm no hay saludo que tape la espera de `oh-my-posh init` (~0,1 s): se usa la linea que
    # imprimio otra sesion, que es siempre la misma salvo el id de sesion, con una copia del tema ya
    # leido que oh-my-posh guarda por sesion (pwsh.<id>.omp.cache, al lado de su script). Vale si es
    # posterior al ultimo cambio del tema (asi editar el .omp.json la invalida) y estan los dos
    # archivos. Despues del primer prompt se vuelve a generar en otro hilo, con una sesion que no
    # dibuja prompts (asi su archivo no cambia mientras se copia) y por si se actualizo oh-my-posh.
    # Copia en Ethereon: apps/etherm/bench/profile-etherm.ps1.
    $cached = $null
    if ($env:TERM_PROGRAM -eq 'Etherm' -and $Defer) {
        $cache = "$env:LOCALAPPDATA\etherm\omp-$poshTheme.txt"
        $global:__ompCacheRefresh = @{ Config = $config; Cache = $cache }
        try {
            $c = [IO.FileInfo]::new($cache); $cfg = [IO.FileInfo]::new($config)
            if ($c.Exists -and $cfg.Exists -and $c.LastWriteTimeUtc -gt $cfg.LastWriteTimeUtc) {
                $line = [IO.File]::ReadAllText($cache)
                if ($line -match '^\$env:POSH_SESSION_ID = "(?<id>[^"]+)";& ''(?<file>[^'']+)''\s*$' -and [IO.File]::Exists($Matches.file)) {
                    $dir = [IO.Path]::GetDirectoryName($Matches.file)
                    $id = [guid]::NewGuid()
                    [IO.File]::Copy("$dir\pwsh.$($Matches.id).omp.cache", "$dir\pwsh.$id.omp.cache")
                    $cached = "`$env:POSH_SESSION_ID = `"$id`";& '$($Matches.file)'"
                }
            }
        } catch {}
    }
    if (-not $cached) { try {
        $psi = [Diagnostics.ProcessStartInfo]::new('oh-my-posh.exe')
        foreach ($a in 'init', 'pwsh', '--config', $config) { $psi.ArgumentList.Add($a) }
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
        $init = [Diagnostics.Process]::Start($psi)
    } catch {} }
    $global:__shellThemePending = @{ Athanor = $isAthanor; Palette = $palette; Config = $config; Init = $init; Defer = [bool]$Defer; Cached = $cached }
    if (-not $Defer) { Complete-ShellTheme }
    $isAthanor
}

# La segunda mitad de Set-ShellTheme: carga el prompt de oh-my-posh y pone los colores de PSReadLine.
function Complete-ShellTheme {
    $t = $global:__shellThemePending
    if (-not $t) { return }
    $global:__shellThemePending = $null
    $isAthanor = $t.Athanor
    $palette = $t.Palette
    $initScript = $t.Cached
    if ($t.Init) {
        try {
            $initScript = $t.Init.StandardOutput.ReadToEnd()
            $t.Init.WaitForExit()
            if ($t.Init.ExitCode -ne 0) { $initScript = $null }
        } catch { $initScript = $null }
    }
    # Al arrancar, el script de init de oh-my-posh corre sin la linea que pide el prompt de continuacion (el
    # `> ` de un comando de varias lineas): es otro arranque del exe, ~0,1 s. Esa misma linea corre en su
    # modulo apenas aparece el primer prompt (OnIdle, mas abajo). Si una version nueva de oh-my-posh la
    # cambia, el script corre tal cual.
    $secondary = 'Set-PSReadLineOption -ContinuationPrompt ((Invoke-Utf8Posh @("print", "secondary", "--shell=$script:ShellName")) -join "`n")'
    $ran = $false
    if ($initScript -and $t.Defer -and $initScript -match '^\$env:POSH_SESSION_ID = "(?<id>[^"]+)";& ''(?<file>[^'']+)''\s*$') {
        try {
            $code = [IO.File]::ReadAllText($Matches.file)
            if ($code.Contains($secondary)) {
                $env:POSH_SESSION_ID = $Matches.id
                & ([scriptblock]::Create($code.Replace($secondary, ''))) | Out-Null
                $global:__ompSecondary = $secondary
                $ran = $true
            }
        } catch {}
    }
    # Si no se pudo lanzar o fallo, como siempre (asi tambien se ve el error de oh-my-posh).
    if ($ran) {}
    elseif ($initScript) { $initScript | Invoke-Expression | Out-Null }
    else { oh-my-posh init pwsh --config $t.Config | Invoke-Expression | Out-Null }

    if ($isAthanor) {
        $p = ([IO.File]::ReadAllText("$HOME\.config\athanor\palettes.json") | ConvertFrom-Json).$palette
        Set-PSReadLineOption -Colors @{
            Default          = $p.fg
            Command          = $p.fg
            Parameter        = $p.ansi[7]
            String           = $p.ansi[10]
            Operator         = $p.ansi[6]
            Variable         = $p.ansi[11]
            Number           = $p.warn
            Comment          = $p.dim
            Error            = $p.ansi[1]
            InlinePrediction = $p.dim
        }
    } else {
        Set-PSReadLineOption -Colors @{
            Default          = "#ffffe3"
            Command          = "#ffffe3"
            Parameter        = "#c0caf5"
            String           = "#9ece6a"
            Operator         = "#89ddff"
            Variable         = "#bb9af7"
            Number           = "#ff9e64"
            Comment          = "#565f89"
            Error            = "#f7768e"
            InlinePrediction = "#565f89"
        }
    }
}
$athanor = Set-ShellTheme -Defer

# Con athanor va el splash de grabados; con illusi0n, anifetch.
# En la terminal integrada de VS Code no se muestra ninguno; por OpenSSH, solo el splash (anifetch no).
function Show-Greeting {
    if ($global:athanor) {
        & "$HOME\.config\athanor\splash.ps1"
    } elseif ($env:TERM_PROGRAM -ne 'vscode' -and -not $env:SSH_CONNECTION) {
        anifetch "C:\Users\Martin\.config\fastfetch\blackhole.mp4" -W 55 -H 50 -ca "--symbols braille --fg-only" --loop 0 --center
    }
}

# `theme` lista los temas y las paletas de athanor y cambia entre ellos. Al cambiar rehace prompt, colores y saludo en esta misma
# sesion. No recarga el perfil entero: volver a fijar el encoding de la consola dejaba el teclado muerto.
function theme {
    if (& "$HOME\.config\athanor\theme.ps1" @args) {
        Start-Sleep -Milliseconds 800   # la terminal tarda un momento en aplicar fuente y tamaño nuevos
        $global:athanor = Set-ShellTheme
        Clear-Host
        Show-Greeting
    }
}

# --- Terminal Icons (carga diferida) ---
# Import-Module normal tarda ~440ms y bloquea el arranque.
# Get-ChildItem ya existe como comando, así que el autoload de PowerShell
# NO dispara la carga del módulo solo. En cambio, difiere la carga al
# evento OnIdle: se importa justo después de que el prompt ya está
# dibujado y esperando input, así el arranque se siente instantáneo.
$null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    # El prompt de continuacion de oh-my-posh que se dejo para despues al arrancar (ver Complete-ShellTheme):
    # la misma linea de su script de init, corrida dentro de su modulo.
    if ($global:__ompSecondary) {
        $line = $global:__ompSecondary
        $global:__ompSecondary = $null
        try { & (Get-Module oh-my-posh-core) ([scriptblock]::Create($line)) } catch {}
    }
    # Etherm: la linea de oh-my-posh para la proxima sesion (ver Set-ShellTheme), en otro hilo.
    if ($global:__ompCacheRefresh) {
        $r = $global:__ompCacheRefresh
        $global:__ompCacheRefresh = $null
        $ps = [powershell]::Create()
        $null = $ps.AddScript({
            param($config, $cache)
            $line = (& oh-my-posh.exe init pwsh --config $config) -join ''
            if ($LASTEXITCODE -eq 0 -and $line -match "& '[^']+'\s*$") {
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($cache))
                [IO.File]::WriteAllText("$cache.$PID", $line.Trim())
                [IO.File]::Move("$cache.$PID", $cache, $true)
            }
        }).AddArgument($r.Config).AddArgument($r.Cache)
        $null = $ps.BeginInvoke()
    }
    Import-Module Terminal-Icons
    Unregister-Event -SourceIdentifier PowerShell.OnIdle -ErrorAction SilentlyContinue
}

# --- Keybinding para alternar vista de predicciones ---
Set-PSReadLineKeyHandler -Key "Ctrl+f" `
                         -BriefDescription "AlternarVistaPrediccion" `
                         -LongDescription "Cambia entre vista en línea y lista para las predicciones de PSReadLine" `
                         -ScriptBlock {
    $options = Get-PSReadLineOption
    if ($options.PredictionViewStyle -eq "InlineView") {
        Set-PSReadLineOption -PredictionViewStyle ListView
    } else {
        Set-PSReadLineOption -PredictionViewStyle InlineView
    }
}

# --- Etherm: Ctrl+Alt+Shift+F12 vuelve a dibujar el prompt ---
# El Etherm de repuesto (etherm --resident) la manda al mostrarse si cambio el minuto: su prompt (y
# su hora) es de cuando se abrio.
if ($etherm) {
    Set-PSReadLineKeyHandler -Chord 'Ctrl+Alt+Shift+F12' -ScriptBlock { [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt() }
}

# --- Saludo inicial ---
# Mientras se dibuja, `oh-my-posh init` sigue corriendo; despues se termina de cargar el prompt.
# En Etherm no: el splash lo dibuja Etherm antes de abrir la shell (`theme` si lo vuelve a mostrar).
if ($interactive -and -not $etherm) { Show-Greeting }
Complete-ShellTheme

# --- Ir al escritorio si arrancamos en $HOME ---
if ($pwd.path -eq $HOME -and $env:TERM_PROGRAM -ne 'vscode') { cd desktop }

# >>> etherm >>>
# Etherm: las opciones de PSReadLine y del prompt que se eligen en Etherm (Ctrl+,) estan en un archivo
# que genera Etherm (~\.config\etherm\shell\etherm.ps1; sin opciones no existe). Ctrl+Alt+Shift+F11,
# que manda Etherm cuando cambian, lo vuelve a leer. Lo agrego "Connect to my profile" de Etherm (el
# perfil de antes quedo en un .bak-etherm-*); "Disconnect" lo saca. Fuera de Etherm no hace nada.
if ($env:TERM_PROGRAM -eq 'Etherm') {
    $global:__ethermPs1 = if ($env:ETHERM_CONFIG_DIR) { "$env:ETHERM_CONFIG_DIR\shell\etherm.ps1" } else { "$HOME\.config\etherm\shell\etherm.ps1" }
    Set-PSReadLineKeyHandler -Chord 'Ctrl+Alt+Shift+F11' -ScriptBlock {
        $global:__ethermNow = 1
        try { if ([IO.File]::Exists($global:__ethermPs1)) { . $global:__ethermPs1 } } finally { $global:__ethermNow = $null }
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
    }
    if ([IO.File]::Exists($global:__ethermPs1)) { . $global:__ethermPs1 }
}
# <<< etherm <<<
