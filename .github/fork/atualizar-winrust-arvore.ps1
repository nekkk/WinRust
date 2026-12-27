# Atualiza todos os programas do WinRust ja instalados para esta versao, que inclui a arvore de pastas.
# Atualizar:  powershell -ExecutionPolicy Bypass -File .\atualizar-winrust-arvore.ps1
# Voltar ao oficial:  powershell -ExecutionPolicy Bypass -File .\atualizar-winrust-arvore.ps1 -Oficial
param([switch]$Oficial)
$ErrorActionPreference = 'Stop'
$sha = '__SHA__'
$instalado = "$env:ProgramFiles\WinRust\WinRust.exe"
$rx = "$env:ProgramFiles\rust-explorer\rust-explorer.exe"

$eu = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $eu.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abra o PowerShell como administrador e rode de novo.' }
if (-not (Test-Path $instalado)) { throw "Nao achei $instalado. O WinRust esta instalado?" }

function Rodar($exe, $argumentos) {
    # sem -Wait: ele esperaria tambem a barra e a area de trabalho que o instalador abre, e nunca terminaria
    $p = Start-Process $exe -ArgumentList $argumentos -PassThru -WindowStyle Hidden
    $null = $p.Handle   # sem isto o ExitCode vem vazio
    if (-not $p.WaitForExit(900000)) { throw "'$argumentos' nao terminou em 15 minutos. Veja o fim de $env:ProgramData\plugin-launcher\install.log" }
    if ($p.ExitCode) { throw "'$argumentos' terminou com erro $($p.ExitCode). Veja o fim de $env:ProgramData\plugin-launcher\install.log" }
}

if ($Oficial) {
    Rodar $instalado 'autoupdate on'
    'Atualizacao automatica religada: o WinRust poe a versao oficial de volta sozinho em ate uma hora (sem a arvore de pastas).'
    return
}

$novo = Join-Path $PSScriptRoot 'WinRust-arvore.exe'
if (-not (Test-Path $novo)) { throw 'Deixe o WinRust-arvore.exe na mesma pasta deste script.' }
if ((Get-FileHash $novo -Algorithm SHA256).Hash -ne $sha) { throw 'O WinRust-arvore.exe nao confere com o esperado. Baixe de novo.' }
Unblock-File $novo
Rodar $novo 'autoupdate off'   # senao o WinRust troca tudo pela versao oficial, sem a arvore
'Atualizando os programas instalados; pode levar alguns minutos e a barra e a area de trabalho podem piscar...'
Rodar $novo 'update all --yes'
Get-Process rust-explorer -ErrorAction SilentlyContinue | Stop-Process -Force
"Pronto. Rust Explorer instalado: $((Get-FileHash $rx -Algorithm SHA256).Hash.Substring(0, 12))"
'Saia da conta do Windows e entre de novo para tudo usar a versao nova.'
