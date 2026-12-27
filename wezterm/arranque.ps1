# arranque.ps1 — el menú de arranque de WezTerm, estilo GRUB (compu de Aarón).
# WezTerm lo abre en cada pestaña nueva (default_prog en wezterm.lua) y elegís qué arranca.
# Menú: 1-9 directo · ↑↓ o j/k + Enter · 0 edita · Esc o q cierra. Sin tocar nada, a los 5 s abre la primera.
# Editar (0): e cambia · a agrega · d borra · m mueve · r vuelve al de fábrica. Se guarda solo en un .json
# con el mismo nombre, al lado de este archivo (también se puede tocar con el Bloc de notas).
# En un panel dividido (PLOX_NOGREET=1, de los atajos de .wezterm.lua) sale sin el cartel, como el saludo de Linux.
# Guardado en UTF-8 con BOM: sin el BOM, el PowerShell 5 de Windows rompe los acentos y el cartel.
# Los colores van por la consola de Windows (no con códigos ANSI): andan en cualquier PowerShell
# y toman la paleta de tu tema de WezTerm.

$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$EsperaSegundos = 5
$archivo = [IO.Path]::ChangeExtension($PSCommandPath, '.json')

$cartel = @(
  '██████╗ ██╗      ██████╗ ██╗  ██╗███████╗███╗   ███╗'
  '██╔══██╗██║     ██╔═══██╗╚██╗██╔╝██╔════╝████╗ ████║'
  '██████╔╝██║     ██║   ██║ ╚███╔╝ █████╗  ██╔████╔██║'
  '██╔═══╝ ██║     ██║   ██║ ██╔██╗ ██╔══╝  ██║╚██╔╝██║'
  '██║     ███████╗╚██████╔╝██╔╝ ██╗███████╗██║ ╚═╝ ██║'
  '╚═╝     ╚══════╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝╚═╝     ╚═╝'
)
$degrade = 'DarkGreen', 'Green', 'Green', 'Cyan', 'Cyan', 'DarkCyan'
$es = try { [Globalization.CultureInfo]::GetCultureInfo('es-AR') } catch { [Globalization.CultureInfo]::CurrentCulture }
$pwsh = if (Get-Command pwsh.exe -ErrorAction SilentlyContinue) { 'pwsh.exe' } else { 'powershell.exe' }

# Los comandos se escriben como en PowerShell. El '~' de wsl va entre comillas: el PowerShell 7 lo
# cambiaría por la carpeta de Windows. El VPS, por su nombre de Tailscale (MagicDNS), nunca la IP.
function DeFabrica {
  $script:lista = [Collections.ArrayList]@(
    [pscustomobject]@{ nombre = 'Linux';      nota = 'WSL, tu Ubuntu de siempre';   comando = "wsl.exe --cd '~'" }
    [pscustomobject]@{ nombre = 'PowerShell'; nota = 'Windows';                     comando = "$pwsh -NoLogo" }
    [pscustomobject]@{ nombre = 'VPS';        nota = 'ssh, directo a areadepapel';  comando = "ssh -t -o ConnectTimeout=8 ploxem@vps 'cd ~/areadepapel; exec `$SHELL -l'" }
    [pscustomobject]@{ nombre = 'CMD';        nota = 'la consola vieja de Windows'; comando = 'cmd.exe' }
  )
}

function Cargar {
  $script:avisoCarga = ''
  if (-not (Test-Path $archivo)) { DeFabrica; return }
  try {
    $leido = [IO.File]::ReadAllText($archivo) | ConvertFrom-Json -ErrorAction Stop
    $script:lista = [Collections.ArrayList]@($leido | Where-Object { $_.nombre -and $_.comando } | ForEach-Object {
      [pscustomobject]@{ nombre = "$($_.nombre)"; nota = "$($_.nota)"; comando = "$($_.comando)" } })
  } catch {
    DeFabrica
    $script:avisoCarga = "⚠ $(Split-Path $archivo -Leaf) tiene un error: uso el menú de fábrica (si editás, se pisa)"
  }
}

function Guardar {
  try {
    $json = ConvertTo-Json -InputObject @($script:lista) -Depth 3
    [IO.File]::WriteAllText($archivo, $json, (New-Object Text.UTF8Encoding $false))
    $script:avisoCarga = ''
    return 'Guardado.'
  } catch { return "No pude guardar: $($_.Exception.Message)" }
}

function Escribir([string]$texto, [string]$color = 'Gray', [string]$fondo = '') {
  if ($fondo) { Write-Host $texto -ForegroundColor $color -BackgroundColor $fondo -NoNewline }
  else { Write-Host $texto -ForegroundColor $color -NoNewline }
}

# Cada renglón se rellena con espacios hasta el ancho: así redibujar pisa lo anterior sin parpadeo.
function Renglon([string]$texto = '', [string]$color = 'Gray') {
  Escribir $texto.PadRight($script:ancho) $color
  Write-Host ''
}

function Opcion([int]$sel, [int]$i, [string]$numero, [string]$nombre, [string]$nota, [string]$color, [string]$marca = '▶') {
  $txt = ' [{0}]  {1,-11} {2}' -f $numero, $nombre, $nota
  $lugar = $script:ancho - 3
  if ($txt.Length -gt $lugar) { $txt = $txt.Substring(0, $lugar - 1) + '…' }
  Escribir '  '
  if ($i -eq $sel) { Escribir ($marca + $txt.PadRight($lugar)) 'Black' 'Green' } else { Escribir (' ' + $txt.PadRight($lugar)) $color }
  Write-Host ''
}

function Medir {
  $script:ancho = [Math]::Max(20, [Math]::Min(64, [Console]::WindowWidth - 1))
  $script:conCartel = [Console]::WindowWidth -ge 58 -and [Console]::WindowHeight -ge (16 + $script:lista.Count) -and
                      -not $env:PLOX_NOGREET
}

function Dibujar([int]$sel, [int]$quedan) {
  $n = $script:lista.Count
  [Console]::SetCursorPosition(0, 0)
  Renglon
  if ($script:conCartel) {
    for ($i = 0; $i -lt $cartel.Count; $i++) { Renglon ('  ' + $cartel[$i]) $degrade[$i] }
    Renglon
  }
  Renglon ('  {0} · {1}' -f $env:COMPUTERNAME, (Get-Date).ToString('dddd d/MM · HH:mm', $es)) 'DarkGray'
  if ($script:avisoCarga) { Renglon "  $($script:avisoCarga)" 'Red' }
  Renglon
  for ($i = 0; $i -lt $n; $i++) { Opcion $sel $i ($i + 1) $script:lista[$i].nombre $script:lista[$i].nota 'Green' }
  Renglon
  Opcion $sel $n 0 'Editar' 'agregar, borrar o mover opciones' 'DarkGray'
  Renglon
  if ($n) { Renglon ('  ↑↓ elegís · Enter abre · 1-{0} directo · 0 edita · Esc cierra' -f [Math]::Min($n, 9)) 'DarkGray' }
  else { Renglon '  El menú está vacío: 0 para armarlo · Esc cierra' 'DarkGray' }
  if ($quedan -gt 0) { Renglon ('  abre {0} en {1}…' -f $script:lista[$sel].nombre, $quedan) 'DarkGray' } else { Renglon }
}

# Devuelve la opción elegida (desde 0), -1 si cerró o -2 si quiere editar.
function Elegir {
  Medir
  $n = $script:lista.Count
  $sel = 0; $decimas = $EsperaSegundos * 10; $contando = $n -gt 0
  try { [Console]::CursorVisible = $false } catch {}
  [Console]::Clear()
  Dibujar $sel $(if ($contando) { $EsperaSegundos } else { 0 })
  while ($true) {
    if ([Console]::KeyAvailable) {
      $k = [Console]::ReadKey($true)
      $contando = $false
      $d = [int]$k.KeyChar - 48
      if ($d -eq 0) { return -2 }
      if ($d -ge 1 -and $d -le [Math]::Min($n, 9)) { return $d - 1 }
      switch ($k.Key.ToString()) {
        { $_ -in 'UpArrow', 'K' }   { $sel = ($sel + $n) % ($n + 1) }
        { $_ -in 'DownArrow', 'J' } { $sel = ($sel + 1) % ($n + 1) }
        'Enter'                     { if ($sel -eq $n) { return -2 } else { return $sel } }
        { $_ -in 'Escape', 'Q' }    { return -1 }
      }
      Dibujar $sel 0
    } elseif ($contando) {
      Start-Sleep -Milliseconds 100
      $decimas--
      if ($decimas -le 0) { return $sel }
      if ($decimas % 10 -eq 0) { Dibujar $sel ($decimas / 10) }
    } else {
      Start-Sleep -Milliseconds 40
    }
  }
}

# ── Editar ────────────────────────────────────────────────────────────────────────────────────

function DibujarEditor([int]$sel, [bool]$moviendo, [string]$aviso) {
  Medir
  [Console]::Clear()
  Renglon
  Renglon '  ⚙  EDITAR EL MENÚ · se guarda solo' 'Cyan'
  Renglon
  $n = $script:lista.Count
  if (-not $n) { Renglon '  (vacío: tocá a para agregar una opción)' 'DarkGray' }
  $marca = if ($moviendo) { '⇅' } else { '▶' }
  for ($i = 0; $i -lt $n; $i++) { Opcion $sel $i ($i + 1) $script:lista[$i].nombre $script:lista[$i].comando 'Green' $marca }
  Renglon
  if ($moviendo) { Renglon '  ↑↓ lo llevás · Enter lo deja' 'Yellow' }
  else {
    Renglon '  ↑↓ elegís · e cambia · a agrega · d borra · m mueve' 'DarkGray'
    Renglon '  r vuelve al de fábrica · Esc vuelve al menú' 'DarkGray'
  }
  Renglon '  El primero es el que se abre solo.' 'DarkGray'
  if ($aviso) { Renglon "  $aviso" 'Green' }
}

function Entrada([string]$titulo) {
  [Console]::Clear()
  try { [Console]::CursorVisible = $true } catch {}
  Write-Host ''
  Escribir "  $titulo" 'Cyan'; Write-Host ''
  Write-Host ''
}

function Preguntar([string]$que, [string]$actual) {
  $r = "$(Read-Host ('  {0} [{1}]' -f $que, $actual))".Trim()
  if ($r) { return $r } else { return $actual }
}

function Confirmar([string]$pregunta) {
  Write-Host ''
  Escribir "  $pregunta (s/n) " 'Yellow'
  return ([Console]::ReadKey($true)).Key -eq 'S'
}

function Editor {
  $sel = 0; $moviendo = $false; $aviso = ''
  while ($true) {
    try { [Console]::CursorVisible = $false } catch {}
    DibujarEditor $sel $moviendo $aviso
    $aviso = ''
    $n = $script:lista.Count
    $tecla = ([Console]::ReadKey($true)).Key.ToString()
    if ($moviendo) {
      $a = -1
      if ($tecla -eq 'UpArrow' -and $sel -gt 0) { $a = $sel - 1 }
      if ($tecla -eq 'DownArrow' -and $sel -lt $n - 1) { $a = $sel + 1 }
      if ($a -ge 0) { $x = $script:lista[$sel]; $script:lista[$sel] = $script:lista[$a]; $script:lista[$a] = $x; $sel = $a }
      if ($tecla -in 'Enter', 'M', 'Escape') { $moviendo = $false; $aviso = Guardar }
      continue
    }
    switch ($tecla) {
      { $_ -in 'UpArrow', 'K' }   { if ($n) { $sel = ($sel + $n - 1) % $n } }
      { $_ -in 'DownArrow', 'J' } { if ($n) { $sel = ($sel + 1) % $n } }
      'M'                         { if ($n -gt 1) { $moviendo = $true } }
      { $_ -in 'E', 'Enter' } {
        if ($n) {
          $o = $script:lista[$sel]
          Entrada "Cambiar «$($o.nombre)» · Enter deja lo que está entre corchetes"
          $o.nombre = Preguntar 'Nombre' $o.nombre
          $o.nota = Preguntar 'Qué es' $o.nota
          $o.comando = Preguntar 'Comando' $o.comando
          $aviso = Guardar
        }
      }
      'A' {
        Entrada 'Opción nueva · nombre vacío = cancelar'
        $nombre = "$(Read-Host '  Nombre')".Trim()
        if ($nombre) {
          $nota = "$(Read-Host '  Qué es (opcional)')".Trim()
          Escribir '  El comando, como en PowerShell (ej: ssh usuario@maquina · wsl.exe -d Debian)' 'DarkGray'; Write-Host ''
          $comando = "$(Read-Host '  Comando')".Trim()
          if ($comando) {
            [void]$script:lista.Add([pscustomobject]@{ nombre = $nombre; nota = $nota; comando = $comando })
            $sel = $script:lista.Count - 1
            $aviso = Guardar
          }
        }
      }
      { $_ -in 'D', 'Delete' } {
        if ($n -and (Confirmar "¿Borro «$($script:lista[$sel].nombre)»?")) {
          $script:lista.RemoveAt($sel)
          $sel = [Math]::Max(0, [Math]::Min($sel, $script:lista.Count - 1))
          $aviso = Guardar
        }
      }
      'R' { if (Confirmar '¿Vuelvo al menú de fábrica? Se pierde lo que cambiaste') { DeFabrica; $sel = 0; $aviso = Guardar } }
      { $_ -in 'Escape', 'Q' } { return }
    }
  }
}

# ── Arranque ──────────────────────────────────────────────────────────────────────────────────

Cargar
while ($true) {
  $i = Elegir
  if ($i -eq -2) { Editor; continue }
  [Console]::Clear()
  try { [Console]::CursorVisible = $true } catch {}
  if ($i -lt 0) { exit 0 }
  $o = $script:lista[$i]
  $Host.UI.RawUI.WindowTitle = $o.nombre
  Escribir ('» {0}…' -f $o.nombre) 'DarkGray'; Write-Host ''
  # Sin capturar la salida: así el programa (wsl, ssh) recibe la terminal de verdad.
  $fallo = $null; $global:LASTEXITCODE = 0
  try { & ([scriptblock]::Create($o.comando)) } catch { $fallo = $_.Exception.Message }
  $cortado = $o.comando -match '^\s*ssh(\.exe)?\s' -and $LASTEXITCODE -eq 255
  if ($fallo -or $cortado) {
    Write-Host ''
    if ($fallo) { Escribir "  No pude abrir «$($o.nombre)»: $fallo" 'Red' }
    else { Escribir "  No llego a «$($o.nombre)» (o se cortó). ¿Está prendido Tailscale?" 'Red' }
    Write-Host ''
    Escribir '  Tocá una tecla para volver al menú.' 'DarkGray'; Write-Host ''
    [void][Console]::ReadKey($true)
    continue
  }
  exit 0
}
