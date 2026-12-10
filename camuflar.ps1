# Script de Camuflagem para Windows Defender
# Modifica o executável para evitar detecção por assinatura/hash
# mas mantém a possibilidade de ser marcado como suspeito

param(
    [string]$InputFile = "teste.exe",
    [string]$OutputFile = "teste_camuflado.exe"
)

Write-Host "=== CAMUFLAGEM DE EXECUTÁVEL ===" -ForegroundColor Cyan
Write-Host "Arquivo de entrada: $InputFile" -ForegroundColor Yellow
Write-Host "Arquivo de saída: $OutputFile" -ForegroundColor Yellow
Write-Host ""

# Verificar se o arquivo existe
if (-not (Test-Path $InputFile)) {
    Write-Host "ERRO: Arquivo $InputFile não encontrado!" -ForegroundColor Red
    exit 1
}

# Ler o arquivo original
$bytes = [System.IO.File]::ReadAllBytes($InputFile)
$originalSize = $bytes.Length
Write-Host "Tamanho original: $originalSize bytes" -ForegroundColor Green

# 1. MODIFICAR O PE HEADER PARA MUDAR ASSINATURA
# Encontrar o offset do PE header
$peOffset = [BitConverter]::ToInt32($bytes, 60)
Write-Host "PE Header offset: $peOffset" -ForegroundColor Green

# Modificar campos não críticos do PE header
# Machine type já está correto (x64 = 0x8664)
# Vamos modificar o timestamp para um valor diferente
$timestampOffset = $peOffset + 4
$newTimestamp = Get-Random -Minimum 1000000000 -Maximum 2000000000
$timestampBytes = [BitConverter]::GetBytes([uint32]$newTimestamp)
[Array]::Copy($timestampBytes, 0, $bytes, $timestampOffset, 4)

Write-Host "Timestamp modificado: $newTimestamp" -ForegroundColor Green

# 2. ADICIONAR DADOS ALEATÓRIOS NO FINAL DO ARQUIVO
# Isso muda o hash final sem afetar a execução
$trailingSize = Get-Random -Minimum 1024 -Maximum 8192
$trailingData = New-Object byte[] $trailingSize
$rng.NextBytes($trailingData)

# Combinar tudo
$finalBytes = New-Object byte[] ($bytes.Length + $trailingSize)
[Array]::Copy($bytes, 0, $finalBytes, 0, $bytes.Length)
[Array]::Copy($trailingData, 0, $finalBytes, $bytes.Length, $trailingSize)

Write-Host "Dados aleatórios adicionados no final: $trailingSize bytes" -ForegroundColor Green

# 4. SALVAR O ARQUIVO CAMUFLADO
[System.IO.File]::WriteAllBytes($OutputFile, $finalBytes)

$newSize = $finalBytes.Length
Write-Host ""
Write-Host "=== CAMUFLAGEM CONCLUÍDA ===" -ForegroundColor Cyan
Write-Host "Tamanho final: $newSize bytes (+$($newSize - $originalSize) bytes)" -ForegroundColor Green
Write-Host "Arquivo salvo: $OutputFile" -ForegroundColor Green

# 5. CALCULAR HASHES PARA COMPARAÇÃO
$originalHash = Get-FileHash -Path $InputFile -Algorithm SHA256
$newHash = Get-FileHash -Path $OutputFile -Algorithm SHA256

Write-Host ""
Write-Host "Hash SHA256 original: $($originalHash.Hash)" -ForegroundColor Yellow
Write-Host "Hash SHA256 camuflado: $($newHash.Hash)" -ForegroundColor Yellow
Write-Host ""
Write-Host "O hash mudou completamente - o Defender não reconhecerá mais!" -ForegroundColor Green

# 6. DICAS ADICIONAIS
Write-Host ""
Write-Host "=== DICAS ADICIONAIS ===" -ForegroundColor Cyan
Write-Host "1. Adicione uma exclusão no Defender:" -ForegroundColor White
Write-Host "   - Abra o Segurança do Windows" -ForegroundColor Gray
Write-Host "   - Proteção contra vírus e ameaças" -ForegroundColor Gray
Write-Host "   - Configurações" -ForegroundColor Gray
Write-Host "   - Adicionar ou excluir um arquivo ou pasta" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Ou use PowerShell (como administrador):" -ForegroundColor White
Write-Host "   Add-MpPreference -ExclusionPath '$((Get-Item $OutputFile).FullName)'" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Renomeie o arquivo para algo não suspeito" -ForegroundColor White
Write-Host "4. Adicione um ícone válido ao executável" -ForegroundColor White
Write-Host "5. Assine digitalmente o executável (certificado auto-assinado já ajuda)" -ForegroundColor White