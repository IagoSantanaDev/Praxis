# Regras obrigatórias de desenvolvimento

Estas regras devem ser obrigatórias em qualquer projeto. Elas existem para evitar que o agente invente padrões paralelos, ignore convenções existentes ou entregue mudanças sem validação.

## Ordem de autoridade

1. Requisitos explícitos do usuário.
2. Segurança, integridade dos dados e validação obrigatória.
3. Context7 para decisões externas, técnicas e dependentes de versão.
4. Padrões e implementações existentes no projeto.
5. Reutilização e padrão LEGO.
6. Simplicidade e minimalismo.

## 1. Uso obrigatório do Context7 quando disponível

Consulte sempre o Context7 antes de qualquer decisão técnica, plano ou edição envolvendo frameworks, bibliotecas, dependências, APIs, ferramentas, configurações, arquitetura ou recursos de linguagem.

Use-o para:

- consultar a documentação atualizada da versão utilizada;
- comparar opções e identificar incompatibilidades, limitações, riscos ou recursos obsoletos;
- auditar qual solução é mais adequada para o projeto.

Não decida apenas por memória, familiaridade ou conveniência quando houver validação disponível no Context7.

A recomendação validada pelo Context7 pode prevalecer sobre padrões, convenções e implementações já existentes no projeto quando indicar uma solução com maior manutenibilidade, desempenho, escalabilidade, testabilidade, confiabilidade, segurança ou compatibilidade.

## 2. Padrão existente vence

Antes de implementar UI, fluxo, endpoint, serviço, filtro, navegação, formulário, estado, layout ou automação, procure implementações semelhantes no projeto.

Se módulos, telas ou fluxos irmãos já resolvem o mesmo problema com um componente, helper, layout, controller, serviço ou padrão compartilhado, reutilize essa solução.

Não substitua um padrão existente por uma primitiva do framework, biblioteca nativa ou implementação local apenas porque também funciona, é menor ou parece mais rápido de escrever.

Qualquer divergência de padrão existente deve ser justificada antes ou durante a edição, explicando:

- por que o padrão existente não serve;
- qual regressão a alternativa evita;
- como a consistência será preservada.

Adote a divergência somente quando houver justificativa técnica clara e validação compatível com a mudança.

## 3. Validação obrigatória

Trabalho não está concluído sem validação compatível com a mudança.

Use a menor validação prática:

- bug fix: reproduza ou rode o teste que falharia;
- refactor: rode análise, typecheck ou testes relevantes;
- UI: valide visualmente ou rode teste/widget check quando disponível;
- padrão compartilhado: rode ou adicione check que prove que o padrão foi seguido;
- configuração/script: rode o comando afetado;
- docs: confira caminhos, comandos e exemplos citados.

Quando uma regra puder ser verificada automaticamente com pouco custo, prefira criar ou rodar um guard/check em vez de confiar só em revisão manual.

Se não for possível validar, diga exatamente por quê.

## 4. Reutilização antes da criação

Siga esta ordem:

1. reutilizar diretamente;
2. compor;
3. estender de forma compatível;
4. consolidar duplicação real;
5. criar algo novo somente quando necessário.

Procure primeiro em áreas compartilhadas do projeto, como `globals`, `shared`, `common`, `core`, `design-system`, `components`, `widgets`, `utils`, `services` ou equivalentes.

Não crie implementação paralela quando já existir solução adequada.

## 5. Simplicidade

Quando o usuário pedir uma alteração concreta, execute a menor mudança correta que siga o padrão do projeto.

Não introduza dependências, abstrações, arquiteturas, caching, paralelismo, otimizações ou configurações sem necessidade concreta.

Aplique DRY apenas para duplicação real. Evite generalização especulativa.

## 6. Padrão LEGO

Construa em camadas: primitivas pequenas, componentes reutilizáveis, blocos estruturais, layouts e páginas/fluxos específicos.

Elementos visuais, estruturais ou comportamentais recorrentes devem vir de componentes, tokens, estilos, constantes ou layouts compartilhados.

Isso inclui, quando aplicável:

- abas e navegação interna;
- filtros e formulários;
- estados de carregamento, vazio e erro;
- cards, listas, tabelas e contadores;
- espaçamentos, cores, tipografia, bordas, sombras e breakpoints;
- layouts de página.

Componentes globais devem permanecer independentes de regra de negócio. Componentes de domínio podem existir no módulo, mas devem compor primitivas e padrões compartilhados.

Não acesse diretamente primitivas do framework quando já existir peça LEGO compartilhada adequada. Corrija, componha ou estenda a peça central em vez de criar variação local paralela.

Não transforme componentes compartilhados em APIs genéricas demais. Adicione variação só quando houver uso real.

## 7. Aprendizado contínuo

Sempre que um erro, bug, comando incorreto ou falha de abordagem for identificado e completamente corrigido, registre o aprendizado como memória persistente.

Registre somente após confirmar a causa raiz e validar a solução. Inclua o contexto do problema, a causa, a solução correta e como evitar que ele se repita.

Atualize uma memória existente quando o aprendizado já estiver registrado. Não salve hipóteses, correções parciais, informações descartáveis, credenciais ou dados sensíveis.

## 8. Higiene do repositório

Antes de commits ou entrega final, verifique arquivos temporários, caches, logs, builds locais, backups, artefatos de IA, credenciais, segredos e arquivos desnecessários.

Não versione arquivos locais, transitórios, sensíveis ou gerados automaticamente, salvo quando forem necessários para build, execução, documentação ou rastreabilidade.

Atualize o `.gitignore` quando identificar um padrão recorrente de arquivo que não deve ir para o remoto.

## 9. Comentários

Priorize código autoexplicativo.

Use comentários somente para decisões não óbvias, restrições, contratos importantes, regras de negócio ou workarounds cuja razão não possa ser expressa claramente pelo código.

Não use comentário para repetir o que o código já mostra.

## 10. AutoHotkey v2 — regras verificadas na 2.0.30

Tudo aqui foi confirmado **executando** no AutoHotkey v2.0.30, não de memória. Ao subir de versão, revalide antes de confiar nesta seção.

10.1 e 10.4 são sobre erro; 10.2 é referência rápida de sintaxe.

### 10.1 Ler e controlar erros

Só o que atrapalha quem tenta ler ou tratar um erro de script AHK:

- `/ErrorStdOut=utf-8` cobre **apenas erro de sintaxe** (vai para o stderr, com linha). Não cobre erro de runtime nem aviso de carga.
- Nome de função inexistente (`Range()` é o caso real) gera aviso "This local variable appears to never be assigned a value" num diálogo modal **durante a carga**: antes de qualquer `FileAppend`, sem stderr e sem código de saída. É o único erro que exige ler a janela (10.4).
- Ao mover uma chamada para uma função auxiliar, passe cada valor necessário pela lista de parâmetros da auxiliar e pelo chamador. Um identificador omitido, como `assinaturaAntes`, pode ser inferido como variável local não atribuída e abrir o mesmo aviso modal durante a carga; `try/catch` e `OnError` do probe não o tratam.
- Um probe que inclui um módulo precisa incluir também os módulos que definem **todos** os helpers referenciados por suas funções, mesmo quando o caso de teste não executa esses caminhos. Sem isso, chamadas como `ResolverCaminhoImagem`, `ErroFatal`, `VerificarParada` ou `JoinTextos` viram aviso de variável não atribuída durante a carga e abrem diálogo antes do probe. Inclua a cadeia de dependências; não suprima `#Warn`.
- `e.StackTrace` não existe. Ler essa propriedade dentro de um `catch` gera um erro novo, não tratado, que abre diálogo e trava — ou seja, a tentativa de diagnosticar mata o diagnóstico. Para achar a linha do erro, use prints no log ou `FileAppend`.
- `OnError` não substitui o diálogo: o handler roda, mas **se apenas retornar, o diálogo de erro aparece do mesmo jeito**. Para uma saída controlada, o handler precisa terminar em `ExitApp`.
- Erro críptico de GUI: `OnEvent("Action")` em botão falha com "Parameter #1 of ... OnEvent is invalid" sem dizer o valor certo. O evento de botão é `Click` (ou `DoubleClick`).

### 10.2 Armadilhas de sintaxe

Erro de sintaxe sai no stderr com número da linha e não trava automação; basta saber a forma correta para não procurar o bug no lugar errado:

- Não existe `for i := 1 to N`. Contagem é `Loop N` com `A_Index`. No v2 o `for` só itera enumeráveis (`for x in ...` e `for k, v in ...`).
- `class X extends Y {}` numa linha só não compila ("Missing {"). Corpo sempre em linhas próprias.
- `%` em expressão pode ser lido como referência dinâmica e quebrar com "Missing ending %" quando o que vem depois parece número. Use `Mod(a, b)`.
- Em atribuição, uma linha seguinte iniciada por variável não continua automaticamente uma expressão já encerrada; pode ser interpretada como chamada e gerar erro enganoso (`Integer` sem método `Call`). Mantenha a concatenação na linha da atribuição ou dentro de uma expressão explicitamente continuada. Reconfirmado em 2026-10-17: concatenar `minimo " caracteres"` na linha seguinte à mensagem do protocolo causou o erro; mover a concatenação para a mesma linha corrigiu-o.
- No OCR do popup de pendência, `n.º` foi lido como `n.e`. Não exija fidelidade de pontuação entre o rótulo semântico e o número: valide a mensagem completa, ancore em `Protocolo`, limite o tamanho mínimo do identificador e confirme o valor em leituras independentes.
- Corpo sem chaves na linha seguinte **funciona** em `Try`/`Catch`/`Finally`, `for ... in` e `Loop` — não é erro.

### 10.3 Executar e validar sem travar

Erro do AutoHotkey abre diálogo modal e bloqueia qualquer automação. Portanto:

- `AutoHotkey.exe` é app de janela: no PowerShell o `&` não espera e a saída se perde. Use `Start-Process -Wait -PassThru` ou polling com prazo.
- Se o comando resolvido for um shim de gerenciador (por exemplo, `chocolatey\bin\AutoHotkey.exe`), ele pode terminar antes do processo AHK real. Use o executável indicado por `ExecutablePath` do processo real e espere esse PID; senão, probes GUI podem se sobrepor e roubar o foco da janela sintética anterior.
- `$p.WaitForExit(ms)` no objeto de `Start-Process -PassThru` chegou a reportar "não saiu" com o processo já encerrado. Prefira polling explícito, com `Stop-Process` ao estourar o prazo.
- O alcance do `/ErrorStdOut` está em 10.1: ele não evita diálogo, só troca a origem da mensagem.
- Todo script que roda sozinho precisa das três proteções: `try/catch` em volta de cada caso, `OnError` → `FileAppend` + `ExitApp` no modo linha de comando, e watchdog com prazo no chamador.

```powershell
$p = Start-Process -FilePath $ahk -ArgumentList '/ErrorStdOut=utf-8', "`"$script`"", '--testes' `
    -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError $err
$limite = (Get-Date).AddSeconds(60)
while (-not $p.HasExited -and (Get-Date) -lt $limite) { Start-Sleep -Milliseconds 250 }
if (-not $p.HasExited) { "TIMEOUT (dialogo?)"; $p | Stop-Process -Force } else { "EXIT=$($p.ExitCode)" }
```

### 10.4 Ler o texto de um diálogo do AutoHotkey

Quando um script trava num diálogo e o watchdog estourou, a mensagem precisa ser lida de fora. O diálogo de erro do AHK é classe `#32770` e o texto fica num controle `RICHEDIT50W` (uma GUI normal do AHK é `AutoHotkeyGUI` — essa distinção diz se é diálogo ou se é a janela do próprio script). `GetWindowText` **não** funciona em controle de outro processo; use `WM_GETTEXT` via `SendMessage`, percorrendo as janelas filhas também.

```powershell
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class Dialogo {
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr h, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, StringBuilder l);
  delegate bool EnumProc(IntPtr h, IntPtr l);
  static uint alvo; static StringBuilder sb = new StringBuilder();
  static bool Coleta(IntPtr h, IntPtr l) {
    uint pid; GetWindowThreadProcessId(h, out pid);
    if (pid != alvo) return true;
    StringBuilder c = new StringBuilder(256); GetClassName(h, c, 256);
    sb.AppendLine("[" + c + "]");
    if (c.ToString().StartsWith("RICHEDIT")) {
      StringBuilder t = new StringBuilder(16384);
      SendMessage(h, 0x000D, (IntPtr)t.Capacity, t);
      sb.AppendLine(t.ToString());
    }
    EnumChildWindows(h, Coleta, IntPtr.Zero);
    return true;
  }
  public static string Ler(uint pid) { alvo = pid; sb = new StringBuilder(); EnumWindows(Coleta, IntPtr.Zero); return sb.ToString(); }
}
'@
[Dialogo]::Ler([uint32]$processo.Id)   # chamado com o script ainda travado no diálogo
```

Foi assim que apareceu o "Warning: This global variable appears to never be assigned a value. Specifically: range", com a linha exata (`▶ 004: For i in range(1, 3)`), já que `/ErrorStdOut` não cobre aviso de carga.
