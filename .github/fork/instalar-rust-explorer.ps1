# Troca o rust-explorer.exe do WinRust pela versao com arvore de pastas e correcao do frame-rust.
# Instalar:  powershell -ExecutionPolicy Bypass -File .\instalar-rust-explorer.ps1
# Desfazer:  powershell -ExecutionPolicy Bypass -File .\instalar-rust-explorer.ps1 -Restaurar
param([switch]$Restaurar)
$ErrorActionPreference = 'Stop'
$sha = '__SHA__'
$dst = "$env:ProgramFiles\rust-explorer\rust-explorer.exe"
$bak = "$env:ProgramFiles\rust-explorer\rust-explorer.original.exe"
$winrust = "$env:ProgramFiles\WinRust\WinRust.exe"

$eu = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $eu.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abra o PowerShell como administrador e rode de novo.' }
if (-not (Test-Path $dst)) { throw "Nao achei $dst. O WinRust esta instalado em outra pasta?" }

function Trocar($origem) {
    # um exe em uso nao pode ser sobrescrito, mas pode ser renomeado
    $velho = "$dst.$(Get-Date -Format yyyyMMddHHmmss).old"
    Move-Item $dst $velho
    try { Copy-Item $origem $dst } catch { Move-Item $velho $dst; throw }
    Unblock-File $dst
    Get-Process rust-explorer -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep 1
    Remove-Item "$dst.*.old" -Force -ErrorAction SilentlyContinue
}
function AtualizacaoAutomatica($estado) {
    if (Test-Path $winrust) { Start-Process $winrust -ArgumentList 'autoupdate', $estado -Wait }
}

if ($Restaurar) {
    if (-not (Test-Path $bak)) { throw 'Nao ha copia do original para restaurar.' }
    Trocar $bak
    AtualizacaoAutomatica 'on'
    'Original restaurado e atualizacao automatica do WinRust religada.'
} else {
    $novo = Join-Path $PSScriptRoot 'rust-explorer.exe'
    if (-not (Test-Path $novo)) { throw 'Deixe o rust-explorer.exe na mesma pasta deste script.' }
    if ((Get-FileHash $novo -Algorithm SHA256).Hash -ne $sha) { throw 'O rust-explorer.exe nao confere com o esperado. Baixe de novo.' }
    if ((Get-FileHash $dst -Algorithm SHA256).Hash -ne $sha) { Copy-Item $dst $bak -Force }
    AtualizacaoAutomatica 'off'   # senao o WinRust poe o exe oficial de volta em ate uma hora
    Trocar $novo
    'Pronto. A area de trabalho volta em alguns segundos; se nao voltar, saia da conta e entre de novo.'
}
