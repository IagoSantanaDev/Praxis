# Fluxo Baixa (Remessa_Protocolo, fase MOV DOC): decisões e análise

Origem: análise de `remessa-protocolo-movdoc.md` (leitura de código, sem execução), com consulta ao Context7 (documentação do AutoHotkey v2) e rodada de perguntas no modo grilling.

Legenda: **[você]** = decidido pelo usuário. **[IA]** = proposto pela IA, não decidido. Nada aqui foi verificado no MV.

Este arquivo é separado de `decisoes-arquitetura.md`. Nada foi escrito lá.

---

## 1. Decididas pelo usuário

### Estrutura do fluxo
- **[você]** A Baixa recebe **um protocolo por chamada**: abre a Baixa, consulta, coleta, F10 e fecha a própria tela, a cada protocolo. O macro faz o loop pelos protocolos.
- **[você]** A Baixa **sempre abre uma instância nova**. É exceção explícita ao "garantir estado" da seção 1.3 do registro, que continua valendo para o MOV DOC raiz.
- **[você]** O **F7 é removido**. A IA tinha proposto mantê-lo até o roteiro provar que dá para tirar; a decisão é do usuário.
- **[você]** O clique no campo Protocolo depois do F10 (`RP_FocusProtocoloMovDocByClick`, que só existia para o F7) é **removido** junto.
- **[você]** O fluxo termina com F10 e fecha a tela com verificação de saída.

### Clipboard
- **[você]** O clipboard do operador é **salvo e restaurado** durante a leitura de células (`ClipboardAll()`).
- **[você]** O `try/finally` fica **dentro de cada fluxo de tela**, não no macro.

### Erros e casos de borda
- **[você]** Erro em um protocolo da lista **aborta** a execução (comportamento atual, `remessa_protocolo.ahk:128`). Os protocolos já baixados ficam nos itens do resumo.
- **[você]** A Baixa **não tem etapas opcionais**: toda etapa é fatal.
- **[você]** "Todas as contas devolvidas" **deixa de ser erro fatal**: o fluxo devolve zero linhas e avisa, e o macro segue. A IA tinha proposto manter fatal.
- **[você]** "Nenhuma conta coletada" sem nenhuma devolvida **continua erro fatal** (indica falha de leitura da grid).
- **[você]** Protocolo com zero linhas: o fluxo **não faz F10** e só fecha a tela.
- **[você]** Macro sem nenhuma conta no total (todos os protocolos devolvidos): termina **`ok_com_avisos` antes de abrir o FFCV**.

### Níveis dos itens
- **[você]** Conta devolvida = item `aviso`.
- **[você]** Conta com convênio diferente = item `aviso` (não `exige_acao`).
- **[você]** Categoria final com qualquer um dos dois: `ok_com_avisos`.

### Tensão registrada, não resolvida
A decisão põe convênio diferente como `aviso`, mas o código atual o trata como erro "que o operador precisa intervir" (`remessa_protocolo.ahk:288-291`), e a regra da seção 1.3 diz que é erro quando alguém precisa agir. A decisão vale. Falta confirmar se a UI deve destacar esses itens de outro modo.

---

## 2. Propostas da IA (nenhuma decidida)

Todas vêm de leitura de código.

1. **Possível bug no relatório final** (§3.16, `:731-735`): o `if (avisos.Length > 0)` não tem chaves, então só a 1ª linha dele seria condicional. O cabeçalho `PROTOCOLO | CONTA | AVISO` e o `for` rodariam sempre. Palpite: o arquivo pode ter perdido as chaves ao ser copiado; conferir no `.ahk` real. No contrato novo isso some, porque o relatório vira `fim.itens` com `nivel`, sem texto montado nem marcação `[[red]]`.
2. **Loops próprios com `Sleep 100`** (espera da 1ª linha da grid em `:259` e `Loop 100` da coleta) passam a usar o núcleo de polling, para o Parar valer neles (decisão 1.3 do registro).
3. **Não portar os aliases de constante** (`WIN_*`, `RP_*_MS`, `MV_WIN_MOVDOC`), pela decisão 1.8.
4. **Guardar o HWND da tela Baixa** ao abrir (`ahk_id`) em vez de duas constantes de título (armadilha dos colchetes do título MDI). Alternativa: modo de título 1 ou RegEx ancorado, que depende do título da child e deve ser confirmado com o Window Spy.
5. **Unir duplicatas reais**: `RP_CheckGridDevolvido` com `RP_CheckGridRecebido` (muda só o array de classes) e `RP_MovDocPopupVisible` com `RP_MovDocPopupWindowVisible`. Palpite a testar: `ControlGetChecked` com ClassNN direto evitaria 8 enumerações por leitura (o Oracle Forms pode renumerar controles).
6. **F10 sem verificação**: declarar no contrato do fluxo que o chamador garante execução única (decisão 1.8), até o roteiro dizer o que muda na tela depois do F10.
7. **Fechar a Baixa com verificação de saída** (`MV_FecharUltimaTela` ou `MV_WaitTelaSaiu`) em vez de dois `^q` seguidos sem checagem; falha = erro fatal (decisão 1.3).
8. **Erros**: erro fatal do protocolo vira exceção de tipo próprio; devolvidas e convênios diferentes viram itens acumulados no dono do estado (decisão 1.8). Não portar `MV_ClickBySpec` (degrada para clique cego); o `try/catch` que engole exceção de clique vira fatal.
9. **Configurações de topo de arquivo**: `SetKeyDelay`, `SetMouseDelay` e `ListLines` valem para o script todo por causa do `#Include` (seção 2.7). Mover para a infra ou para a função de entrada do macro.
10. **Camadas**: partes (ler célula, ler checkbox, dispensar popup, copiar texto), fluxo de tela Baixa, e no macro a lógica pura (convênio majoritário, filtro, relatório).
11. **Mapa dos logs**: "Processando protocolo N" vira `etapa`; "⏱ ..." e "marcada como recebida" viram `detalhe`; "Conta devolvida" vira item `aviso`.

---

## 3. O que o Context7 confirmou

Três consultas à documentação do AutoHotkey v2:
- `ClipboardAll()` guarda o conteúdo completo do clipboard, e atribuí-lo de volta restaura. `ClipWait` volta na hora se o clipboard já tem dado e espera se está vazio, então o `A_Clipboard := ""` antes do `^c` está correto.
- `WinExist` devolve o HWND da janela de cima que casa. `SetTitleMatchMode` tem os modos 1 (começa com), 2, 3 e RegEx.
- A consulta sobre as funções `Control*` devolveu só a lista de nomes, sem assinatura. Por isso o item 5 acima (ClassNN direto) é palpite.

---

## 4. Pendente

- **Roteiro visual do fluxo Baixa**, escrito pelo usuário. Perguntas: quantas linhas o grid termina tendo; se o popup de fim aparece ou a coleta para por conta repetida; o que muda na tela depois do F10; se a tela fecha sozinha ou com popup; como desfazer a baixa.
- **Risco não verificado**: sem F7 e sem F10 em zero linhas, pode aparecer popup de alteração pendente ao fechar. Só a rodada no MV mostra; o roteiro precisa cobrir.
- Confirmar como a UI trata os itens de convênio diferente (tensão da seção 1).

```
Roteiro visual (preencher com o usuário):
- O que está sendo verificado: fluxo Baixa de um protocolo
- Entradas usadas na rodada: ...
- O que deve aparecer na tela do MV ao final: ...
- O que deve aparecer na interface do Praxis: ...
- Como desfazer a rodada: ...
```

Sem roteiro, o relato de qualquer passo de código diz "não verificado no MV".
