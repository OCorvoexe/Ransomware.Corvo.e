# Script para adicionar exclusão no Windows Defender
# Execute como Administrador

param(
    [string]$FilePath = "C:\Users\ocorv\OneDrive\Desktop\Win32.Ransomware.Chaos.e\Chaos Ransomware\dist\Chaos Ransomware\teste_camuflado.exe"
)

Write-Host "=== CONFIGURANDO EXCLUSÃO NO DEFENDER ===" -ForegroundColor Cyan
Write-Host "Arquivo: $FilePath" -ForegroundColor Yellow
Write-Host ""

# Verificar se está executando como administrador
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "ERRO: Este script precisa ser executado como Administrador!" -ForegroundColor Red
    Write-Host "Clique com botão direito no PowerShell e selecione 'Executar como administrador'" -ForegroundColor Yellow
    exit 1
}

# Verificar se o arquivo existe
if (-not (Test-Path $FilePath)) {
    Write-Host "ERRO: Arquivo não encontrado: $FilePath" -ForegroundColor Red
    exit 1
}

Write-Host "Adicionando exclusão..." -ForegroundColor Green

try {
    # Adicionar exclusão de arquivo
    Add-MpPreference -ExclusionPath $FilePath -ErrorAction Stop
    Write-Host "✓ Exclusão adicionada com sucesso!" -ForegroundColor Green
    Write-Host ""
    
    # Verificar se foi adicionada
    $exclusions = Get-MpPreference | Select-Object -ExpandProperty ExclusionPath
    if ($exclusions -contains $FilePath) {
        Write-Host "✓ Exclusão confirmada na lista do Defender" -ForegroundColor Green
    }
    
    Write-Host ""
    Write-Host "=== EXCLUSÕES ATUAIS ===" -ForegroundColor Cyan
    $exclusions | ForEach-Object { Write-Host "  - $_" -ForegroundColor Gray }
    
} catch {
    Write-Host "ERRO ao adicionar exclusão: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== PRONTO! ===" -ForegroundColor Cyan
Write-Host "O Windows Defender agora ignorará este arquivo." -ForegroundColor Green
Write-Host "Ele pode até marcar como suspeito, mas não será colocado em quarentena." -ForegroundColor Green