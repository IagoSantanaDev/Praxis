# Remessa por Protocolo — fase MOV DOC (passo a passo + globais)

Referência de leitura do fluxo 01 (`RP_*`), `scripts/remessa_protocolo.ahk`.
Documento gerado por leitura de código em 2026-10-04. **Não é evidência de execução:**
automação do MV2000i só vale depois de rodar com o modal na tela.

Constantes compartilhadas vivem em `scripts/mv_session.ahk` (prefixo `MV_`) e estão
listadas aqui na seção [Globais](#globais).

---

## Índice

1. [Setup do script](#1-setup-do-script)
2. [Constantes da fase MOV DOC](#2-constantes-da-fase-mov-doc)
3. [Passo a passo com código](#3-passo-a-passo-com-código)
4. [Globais](#globais)
5. [Contratos das funções `MV_*` usadas](#contratos-das-funções-mv_usadas)
6. [Regras de segurança do fluxo](#regras-de-segurança-do-fluxo)

---

## 1. Setup do script

`scripts/remessa_protocolo.ahk:10-16`

```ahk
; Configuração conservadora para computadores rápidos e lentos.
; Não usar prioridade alta: o Oracle Forms precisa reagir aos eventos de teclado/mouse.
ListLines(false)
SetKeyDelay(10, 10)
SetMouseDelay(-1)
SetDefaultMouseSpeed(0)
SetControlDelay(-1)
```

Entrada: `RunRemessaProtocolo(params)` em `scripts/remessa_protocolo.ahk:132`.

---

## 2. Constantes da fase MOV DOC

`scripts/remessa_protocolo.ahk:22-55`

```ahk
WIN_MOVDOC_BAIXA       := MV_WIN_MOVDOC_BAIXA
WIN_MOVDOC_POPUP       := "Forms ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
; O popup "Informações da Conta" é embarcado na janela FFCV: o título não muda.
; Detectá-lo por controle sentinela dentro de MV_WIN_FFCV_ANY, não por WinTitle próprio.
WIN_FFCV_DATAS         := MV_WIN_FFCV_DATAS
WIN_FFCV_DATAS_OK      := MV_WIN_MSG_USER
WIN_CAPA_REMESSA       := MV_WIN_CAPA_REMESSA
WIN_XML                := MV_WIN_XML_TISS
WIN_XML_PATH_FORM      := MV_WIN_XML_PATH_FORM
WIN_XML_POPUP_SIMNAO   := MV_WIN_MSG_USER

; ── Regiões MOV DOC em coordenadas Client ─────────────────────
; Não usar EditN como contrato: Oracle Forms renumera Edit1/Edit2/Edit15 conforme estado.
; A grid MOV DOC não expõe texto confiável via ControlGetText: usar clique físico,
; Home, Shift+End e Ctrl+C com validação semântica.
MOVDOC_PROTOCOLO_X := 21
MOVDOC_PROTOCOLO_Y := 106
MOVDOC_CONTA_X     := 252
MOVDOC_CONVENIO_X  := 491
MOVDOC_GRID_ROWS_Y := [222, 245, 268, 291]

MOVDOC_CHECK_DEVOLVIDO_CLASSES := ["Button5", "Button4", "Button3", "Button2"]

; Spy em Window Spy do operador (confirmação registrada em 2026-10-01).
;   linha 1 -> Button9; linha 2 -> Button8; linha 3 -> Button7; linha 4 -> Button6
MOVDOC_CHECK_RECEBIDO_CLASSES := ["Button9", "Button8", "Button7", "Button6"]
```

Derivadas dos `MV_*` (aliases locais, `:112-114`):

```ahk
RP_FIELD_FOCUS_SETTLE_MS := MV_FIELD_FOCUS_SETTLE_MS
RP_FIELD_CLEAR_SETTLE_MS := MV_FIELD_CLEAR_SETTLE_MS
RP_KEY_SETTLE_MS         := MV_KEY_SETTLE_MS

RP_FINAL_STABLE_MS             := MV_FINAL_STABLE_MS
RP_FINAL_ACTION_TIMEOUT_MS     := MV_FINAL_ACTION_TIMEOUT_MS
RP_XML_QUERY_MIN_WAIT_MS       := MV_XML_QUERY_MIN_WAIT_MS
```

---

## 3. Passo a passo com código

### 3.1 Abrir a tela de baixa — `RP_AbrirTelaBaixaMovDoc()` `:305`

Atalho `{Alt down}mpb{Alt up}` = Manutenção → Protocolação → Baixa.

```ahk
RP_AbrirTelaBaixaMovDoc() {
    ; Sempre abre uma nova instância da tela funcional. Não reutilizar Baixa já aberta.
    MV_ActivateModule(MV_WIN_MOVDOC_ANY)
    if !MV_WaitWindowStable(MV_WIN_MOVDOC_ANY, MV_MODULE_STABLE_MS, MV_TIMEOUT_LOAD)
        return false

    ; Atalho validado no macro 02: Manutenção → Protocolação → Baixa.
    Send "{Alt down}mpb{Alt up}"

    if !MV_Poll(() => WinExist(WIN_MOVDOC_BAIXA), MV_TIMEOUT_LOAD)
        return false

    return MV_WaitWindowStable(WIN_MOVDOC_BAIXA, MV_TARGET_STABLE_MS, MV_TIMEOUT_LOAD)
}
```

### 3.2 Loop por protocolo — `:158-189`

`ParseProtocolos` (`:1684`) quebra a string por vírgula. Progresso 5 → 45.

```ahk
    Progress(5)

    stageStart := A_TickCount
    for idx, protocolo in protocolos {
        protocolStart := A_TickCount
        Notify("Processando protocolo " protocolo " (" idx "/" protocolos.Length ")")
        result := ProcessarProtocolo(protocolo)

        if !result["ok"] {
            for _, d in result["devolvidas"]
                avisos.Push(d)
            if (avisos.Length > 0)
                return RP_Abort(result["erro"] "`nContas devolvidas:`n" RP_FormatarAvisos(avisos))
            return RP_Abort(result["erro"])
        }

        for _, linha in result["linhas"]
            linhasMovDoc.Push(linha)

        for _, d in result["devolvidas"]
            avisos.Push(d)

        Notify("⏱ MOV DOC protocolo " protocolo ": " MV_FormatDuration(A_TickCount - protocolStart) " | " result["linhas"].Length " linha(s)"
            (result["devolvidas"].Length > 0 ? " | " result["devolvidas"].Length " devolvida(s) não enviada(s)" : ""))
        Progress(5 + (idx / protocolos.Length) * 40)
    }
    RP_RecordTiming(timings, "MOV DOC consultar, coletar e baixar", stageStart, protocolos.Length " protocolo(s), " linhasMovDoc.Length " linha(s)")
```

### 3.3 Orquestrador do protocolo — `ProcessarProtocolo()` `:320`

```ahk
ProcessarProtocolo(protocolo) {
    WinActivate WIN_MOVDOC_BAIXA
    if !RP_SetProtocoloMovDocByClick(protocolo)
        return Map("ok", false, "erro", "Não consegui focar/preencher o campo Protocolo.", "devolvidas", [])

    Sleep MV_DELAY_INPUT
    Send "{F8}"
    erroLeitura := ""
    if !RP_WaitMovDocFirstGridLineReady(protocolo, &primeiraLinhaValida, &estadosIniciais, &erroLeitura)
        return Map("ok", false, "erro", erroLeitura, "devolvidas", [])

    devolvidas := []
    erroColeta := ""
    linhas := RP_ColetarLinhasMovDoc(protocolo, primeiraLinhaValida, devolvidas, estadosIniciais, &erroColeta)
    if (erroColeta != "")
        return Map("ok", false, "erro", erroColeta, "devolvidas", devolvidas)

    if (linhas.Length = 0) {
        if (devolvidas.Length > 0)
            return Map("ok", false, "erro", "Todas as contas do protocolo " protocolo
                " estão marcadas como devolvidas no MOV DOC.", "devolvidas", devolvidas)
        return Map("ok", false, "erro", "Nenhuma conta/convênio foi coletado para o protocolo " protocolo ".", "devolvidas", devolvidas)
    }

    if !RP_FinalizarBaixaProtocolo()
        return Map("ok", false, "erro", "Falha ao salvar/baixar o protocolo " protocolo ".", "devolvidas", devolvidas)

    return Map("ok", true, "linhas", linhas, "devolvidas", devolvidas)
}
```

### 3.4 Digitar protocolo — `RP_SetProtocoloMovDocByClick()` `:353`

Clique em Client (61, 116): `(MOVDOC_PROTOCOLO_X + 40, MOVDOC_PROTOCOLO_Y + 10)`.

```ahk
RP_SetProtocoloMovDocByClick(protocolo) {
    if !WinExist(WIN_MOVDOC_BAIXA)
        return false

    WinActivate WIN_MOVDOC_BAIXA
    if !MV_Poll(() => WinActive(WIN_MOVDOC_BAIXA), 2)
        return false

    CoordMode("Mouse", "Client")
    Click(MOVDOC_PROTOCOLO_X + 40, MOVDOC_PROTOCOLO_Y + 10, 1)
    Sleep RP_KEY_SETTLE_MS
    SendText protocolo
    Sleep RP_KEY_SETTLE_MS
    return true
}
```

### 3.5 F8 + esperar a primeira linha legível — `RP_WaitMovDocFirstGridLineReady()` `:625`

Não espera "estabilidade de contagem de controle": o Forms troca de tela no mesmo HWND
com contagem 1 → 1. Exige **conteúdo**: 8 checkboxes legíveis + 1ª linha com conta e
convênio válidos. Teto de 12 000 ms.

```ahk
RP_WaitMovDocFirstGridLineReady(protocolo, &primeiraLinhaValida, &estadosIniciais, &erro) {
    startedAt := A_TickCount
    erroEstado := ""

    Loop {
        devolvidos := RP_LerDevolvidosVisiveis()
        erroEstado := ""
        for i, _ in MOVDOC_GRID_ROWS_Y {
            if !RP_EstadoCheckboxValido(devolvidos[i]) {
                erroEstado := "Não consegui ler o checkbox Devolvido da linha " i " (controle "
                    . MOVDOC_CHECK_DEVOLVIDO_CLASSES[i] ") do protocolo " protocolo "."
                break
            }
        }

        if (erroEstado = "") {
            recebidos := RP_LerRecebidosVisiveis(devolvidos)
            for i, _ in MOVDOC_GRID_ROWS_Y {
                if (devolvidos[i] = 1)
                    continue
                if !RP_EstadoCheckboxValido(recebidos[i]) {
                    erroEstado := "Não consegui ler o checkbox Recebido da linha " i " (controle "
                        . MOVDOC_CHECK_RECEBIDO_CLASSES[i] ") do protocolo " protocolo "."
                    break
                }
            }

            if (erroEstado = "") {
                conta := RP_ReadMovDocGridField(MOVDOC_CONTA_X, MOVDOC_GRID_ROWS_Y[1], "conta", 150, 300)
                convenio := ""
                if (devolvidos[1] != 1)
                    convenio := RP_ReadMovDocGridField(MOVDOC_CONVENIO_X, MOVDOC_GRID_ROWS_Y[1], "convenio", 150, 300)
                linhaLegivel := (conta != "" && conta != protocolo)
                    && (devolvidos[1] = 1 || (convenio != "" && convenio != protocolo))
                if (linhaLegivel) {
                    Notify("MOV DOC: primeira linha legível após F8 em " (A_TickCount - startedAt) "ms.")
                    primeiraLinhaValida := Map("protocolo", protocolo, "conta", conta, "convenio", convenio)
                    estadosIniciais := Map("devolvidos", devolvidos, "recebidos", recebidos)
                    return true
                }
            }
        }

        if ((A_TickCount - startedAt) >= 12000) {
            if (erroEstado != "")
                erro := erroEstado " Lote interrompido sem salvar."
            else
                erro := "A primeira linha da grid não ficou legível após F8 para o protocolo " protocolo "."
            return false
        }

        Sleep 100
    }
}
```

### 3.6 Ler célula da grid — `RP_ReadMovDocGridField()` `:680`

Clique físico + `Home`+`Shift+End`+`Ctrl+C`. Duas tentativas: 150 ms, depois 300 ms.

```ahk
RP_ReadMovDocGridField(x, y, campo := "", fastTimeoutMs := 150, fallbackTimeoutMs := 300) {
    if !WinExist(WIN_MOVDOC_BAIXA)
        return ""

    WinActivate WIN_MOVDOC_BAIXA
    if !MV_Poll(() => WinActive(WIN_MOVDOC_BAIXA), 2)
        return ""
    CoordMode("Mouse", "Client")

    Click(x + 15, y + 8, 1)
    Sleep RP_KEY_SETTLE_MS
    Send("{Home}{Shift down}{End}{Shift up}")

    valor := RP_CopySelectedText(fastTimeoutMs)
    if RP_GridValueValid(valor, campo)
        return valor

    valor := RP_CopySelectedText(fallbackTimeoutMs)
    if RP_GridValueValid(valor, campo)
        return valor

    return ""
}

RP_CopySelectedText(timeoutMs := 500) {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(timeoutMs / 1000)
        return ""
    return Trim(A_Clipboard)
}
```

Validação semântica (`:712`) — **é o que impede conta/convênio trocados**:

```ahk
RP_GridValueValid(valor, campo := "") {
    valor := Trim(valor)
    if (valor = "")
        return false
    if !RegExMatch(valor, "^\d+$")
        return false
    if (campo = "convenio" && StrLen(valor) >= 4)
        return false
    if (campo = "conta" && StrLen(valor) < 5)
        return false
    return true
}
```

### 3.7 Coletar — `RP_ColetarLinhasMovDoc()` `:369`

Primeiro as 4 linhas visíveis; depois navega de 4 em 4, no máximo 100 vezes.

```ahk
RP_ColetarLinhasMovDoc(protocolo, primeiraLinha := "", avisos := [], estadosIniciais := "", &erro := "") {
    linhas := []
    vistos := Map()
    erro := ""

    RP_ColetarLinhasVisiveisMovDoc(protocolo, linhas, vistos, avisos, estadosIniciais, primeiraLinha, &erro)
    if (erro != "")
        return linhas

    maxIteracoes := 100
    semNovasConsecutivas := 0

    Loop maxIteracoes {
        result := RP_AvancarGridMovDocQuatroLinhas()
        added := RP_ColetarLinhasVisiveisMovDoc(protocolo, linhas, vistos, avisos, "", "", &erro)
        if (erro != "")
            break

        ; Popup de último registro é o sinal mais confiável: parar imediatamente.
        if result["popup"]
            break

        ; Oracle Forms pode atrasar atualização da grid; exigir dois blocos vazios seguidos
        ; evita parar cedo por uma leitura repetida/transitória.
        if (added = 0) {
            semNovasConsecutivas++
            if (semNovasConsecutivas >= 2)
                break
        } else {
            semNovasConsecutivas := 0
        }
    }

    return linhas
}
```

### 3.8 Paginar 4 linhas — `RP_AvancarGridMovDocQuatroLinhas()` `:405`

Ancora na última linha (y 291 → 299), 4× `{Down}` com checagem de popup **antes** de cada
`{Down}` e depois do último. Sem popup, volta para a 1ª linha (y 222 → 230).

```ahk
RP_AvancarGridMovDocQuatroLinhas() {
    CoordMode("Mouse", "Client")
    ultimoY := MOVDOC_GRID_ROWS_Y[MOVDOC_GRID_ROWS_Y.Length]
    Click(MOVDOC_CONTA_X + 15, ultimoY + 8, 1)
    Sleep RP_KEY_SETTLE_MS

    Loop MOVDOC_GRID_ROWS_Y.Length {
        if RP_MovDocPopupWindowVisible() {
            RP_DismissMovDocPopup()
            return Map("popup", true)
        }

        Send "{Down}"
        Sleep RP_KEY_SETTLE_MS
    }

    if RP_MovDocPopupWindowVisible() {
        RP_DismissMovDocPopup()
        return Map("popup", true)
    }

    primeiroY := MOVDOC_GRID_ROWS_Y[1]
    Click(MOVDOC_CONTA_X + 15, primeiroY + 8, 1)
    Sleep RP_KEY_SETTLE_MS
    return Map("popup", false)
}
```

### 3.9 Regra das 4 linhas — `RP_ColetarLinhasVisiveisMovDoc()` `:432`

Ordem obrigatória: **lê todos os Devolvido → só então os Recebido das não devolvidas →
só então clica.**

```ahk
RP_ColetarLinhasVisiveisMovDoc(protocolo, linhas, vistos, avisos := [], estados := "", primeiraLinha := "", &erro := "") {
    added := 0

    ; Primeiro lê todos os estados Devolvido; depois, só para linhas não
    ; devolvidas, lê todos os estados Recebido. Nenhum clique ocorre antes disso.
    if !(estados is Map) {
        devolvidos := RP_LerDevolvidosVisiveis()
        for i, _ in MOVDOC_GRID_ROWS_Y {
            if !RP_EstadoCheckboxValido(devolvidos[i]) {
                erro := "Não consegui ler o checkbox Devolvido da linha " i " (controle "
                    . MOVDOC_CHECK_DEVOLVIDO_CLASSES[i] ") do protocolo " protocolo ". Lote interrompido sem salvar."
                return -1
            }
        }
        recebidos := RP_LerRecebidosVisiveis(devolvidos)
    } else {
        devolvidos := estados["devolvidos"]
        recebidos := estados["recebidos"]
    }

    for i, _ in MOVDOC_GRID_ROWS_Y {
        if !RP_EstadoCheckboxValido(devolvidos[i]) {
            erro := "Não consegui ler o checkbox Devolvido da linha " i " (controle "
                . MOVDOC_CHECK_DEVOLVIDO_CLASSES[i] ") do protocolo " protocolo ". Lote interrompido sem salvar."
            return -1
        }
        if (devolvidos[i] = 1)
            continue
        if !RP_EstadoCheckboxValido(recebidos[i]) {
            erro := "Não consegui ler o checkbox Recebido da linha " i " (controle "
                . MOVDOC_CHECK_RECEBIDO_CLASSES[i] ") do protocolo " protocolo ". Lote interrompido sem salvar."
            return -1
        }
    }

    for i, rowY in MOVDOC_GRID_ROWS_Y {
        if (devolvidos[i] = 1) {
            contaDev := RP_ReadMovDocGridField(MOVDOC_CONTA_X, rowY, "conta")
            if (contaDev != "" && contaDev != protocolo) {
                chave := protocolo "|" contaDev
                if !vistos.Has(chave) {
                    vistos[chave] := true
                    avisos.Push(Map("protocolo", protocolo, "conta", contaDev,
                        "descricao", "Conta devolvida"))
                    Notify("Conta " contaDev " devolvida — não segue para a remessa.")
                }
            } else {
                Notify("Aviso: linha " i " marcada como devolvida, mas não consegui ler a conta dela.")
            }
            continue
        }

        linha := (i = 1 && primeiraLinha is Map) ? primeiraLinha : ""
        if (linha is Map) {
            conta := linha["conta"]
            convenio := linha["convenio"]
        } else {
            conta := RP_ReadMovDocGridField(MOVDOC_CONTA_X, rowY, "conta")
            convenio := RP_ReadMovDocGridField(MOVDOC_CONVENIO_X, rowY, "convenio")
        }

        if (conta = protocolo || convenio = protocolo || conta = "" || convenio = "")
            continue

        if (conta = convenio)
            conta := RP_ReadMovDocGridField(MOVDOC_CONTA_X, rowY, "conta")

        if (conta = "" || convenio = "")
            continue

        key := protocolo "|" conta "|" convenio
        if vistos.Has(key)
            continue

        vistos[key] := true
        if (recebidos[i] = 0) {
            try clicou := MV_ClickFirstControl(WIN_MOVDOC_BAIXA, MOVDOC_CHECK_RECEBIDO_CLASSES[i])
            catch
                clicou := false
            if !clicou {
                erro := "Não consegui marcar Recebido na linha " i " (controle "
                    . MOVDOC_CHECK_RECEBIDO_CLASSES[i] ") da conta " conta
                    . " no protocolo " protocolo ". Lote interrompido sem salvar."
                return -1
            }
            Sleep RP_KEY_SETTLE_MS
            Notify("Conta " conta " marcada como recebida no MOV DOC.")
        } else {
            Notify("Conta " conta " já recebida — controle não alterado.")
        }

        linhas.Push(Map("protocolo", protocolo, "conta", conta, "convenio", convenio))
        added++
    }

    return added
}
```

### 3.10 Checkboxes por ClassNN — `:1045-1112`

Sem coordenada e sem proximidade: o `ClassNN` **é** a linha.

```ahk
RP_CheckGridDevolvido(indiceLinha) {
    if (indiceLinha < 1 || indiceLinha > MOVDOC_GRID_ROWS_Y.Length)
        return ""

    classNN := MOVDOC_CHECK_DEVOLVIDO_CLASSES[indiceLinha]
    try hwnds := WinGetControlsHwnd(WIN_MOVDOC_BAIXA)
    catch
        return ""

    for hwnd in hwnds {
        try ctrlClass := ControlGetClassNN(hwnd)
        catch
            continue
        if (ctrlClass != classNN)
            continue
        try return ControlGetChecked(hwnd)
        catch
            return ""
    }

    return ""
}

RP_LerDevolvidosVisiveis() {
    estado := Map()
    for i, _ in MOVDOC_GRID_ROWS_Y
        estado[i] := RP_CheckGridDevolvido(i)
    return estado
}

RP_CheckGridRecebido(indiceLinha) {
    if (indiceLinha < 1 || indiceLinha > MOVDOC_GRID_ROWS_Y.Length)
        return ""

    classNN := MOVDOC_CHECK_RECEBIDO_CLASSES[indiceLinha]
    try hwnds := WinGetControlsHwnd(WIN_MOVDOC_BAIXA)
    catch
        return ""

    for hwnd in hwnds {
        try ctrlClass := ControlGetClassNN(hwnd)
        catch
            continue
        if (ctrlClass != classNN)
            continue
        try return ControlGetChecked(hwnd)
        catch
            return ""
    }

    return ""
}

RP_LerRecebidosVisiveis(devolvidos) {
    estado := Map()
    for i, _ in MOVDOC_GRID_ROWS_Y {
        if (devolvidos[i] = 1)
            continue
        estado[i] := RP_CheckGridRecebido(i)
    }
    return estado
}

RP_EstadoCheckboxValido(estado) {
    return (Type(estado) = "Integer" && (estado = 0 || estado = 1))
}
```

Três estados, não dois: `""` = não encontrado/ilegível, `0` = não marcado, `1` = marcado.

### 3.11 Popup de fim da grid — `:575-594`

```ahk
RP_MovDocPopupVisible() {
    return WinExist(WIN_MOVDOC_POPUP)
}

RP_MovDocPopupWindowVisible() {
    return WinExist(WIN_MOVDOC_POPUP)
}

RP_DismissMovDocPopup() {
    try {
        if WinExist(WIN_MOVDOC_POPUP) {
            WinActivate WIN_MOVDOC_POPUP
            Sleep RP_KEY_SETTLE_MS
            if !MV_ClickFirstControl(WIN_MOVDOC_POPUP, MV_MODAL_OK_CLASS)
                Send "{Enter}"
            return MV_Poll(() => !WinExist(WIN_MOVDOC_POPUP), 3)
        }
    }
    return false
}
```

### 3.12 Salvar/baixar — `RP_FinalizarBaixaProtocolo()` `:596`

`F10` → clique no campo Protocolo → `F7`. **Sem** popup de confirmação nesse ponto; o `F7`
prepara a próxima consulta. O `Recebido` já foi gravado linha a linha na coleta.

```ahk
RP_FinalizarBaixaProtocolo() {
    ; O estado Recebido já foi tratado por linha durante a coleta.
    ; Fluxo validado: F10 → clicar campo Protocolo → F7.
    ; Não há popup de confirmação aqui; o próximo F8 valida a consulta pela grid legível.
    Send "{F10}"
    Sleep RP_KEY_SETTLE_MS

    if !RP_FocusProtocoloMovDocByClick()
        return false

    Sleep RP_KEY_SETTLE_MS
    Send "{F7}"
    Sleep RP_KEY_SETTLE_MS
    return true
}

RP_FocusProtocoloMovDocByClick() {
    if !WinExist(WIN_MOVDOC_BAIXA)
        return false

    WinActivate WIN_MOVDOC_BAIXA
    if !MV_Poll(() => WinActive(WIN_MOVDOC_BAIXA), 2)
        return false

    CoordMode("Mouse", "Client")
    Click(MOVDOC_PROTOCOLO_X + 40, MOVDOC_PROTOCOLO_Y + 10, 1)
    return true
}
```

### 3.13 Convênio majoritário — `:530`

Empate vai para o **primeiro visto** (preserva ordem de coleta, determinístico).

```ahk
RP_ConvenioMajoritario(linhas) {
    counts := Map()
    ordem := []

    for _, linha in linhas {
        convenio := linha["convenio"]
        if !counts.Has(convenio) {
            counts[convenio] := 0
            ordem.Push(convenio)
        }
        counts[convenio] += 1
    }

    escolhido := ""
    maior := 0
    for _, convenio in ordem {
        if (counts[convenio] > maior) {
            maior := counts[convenio]
            escolhido := convenio
        }
    }
    return escolhido
}
```

### 3.14 Filtro por convênio — `:554`

Divergente vira **pendência** (`erros`, vermelho no relatório); o resto agrupa por protocolo.

```ahk
RP_FiltrarContasPorConvenio(linhas, convenioEscolhido, erros) {
    protocolContas := Map()

    for _, linha in linhas {
        protocolo := linha["protocolo"]
        conta := linha["conta"]
        convenio := linha["convenio"]

        if (convenio != convenioEscolhido) {
            erros.Push(Map("protocolo", protocolo, "conta", conta, "descricao", "Convênio diferente: " convenio))
            continue
        }

        if !protocolContas.Has(protocolo)
            protocolContas[protocolo] := []
        protocolContas[protocolo].Push(Map("conta", conta, "convenio", convenio))
    }

    return protocolContas
}
```

### 3.15 Fechar a baixa antes do FFCV — `:203-221`

Dois `^q`. Precisa vir **antes** de `MV_EnsureFFCV`, senão o Ctrl+Q fica ambíguo entre as duas
janelas.

```ahk
    ; Contas coletadas no MOV DOC: fechar a tela de baixa antes de passar ao FFCV.
    ; Precisa vir antes de MV_EnsureFFCV, que ativa o FFCV e tornaria o Ctrl+Q ambíguo
    ; entre as duas janelas.
    ;
    ; Usa MV_WIN_MOVDOC_ANY (a raiz) e não MV_WIN_MOVDOC_BAIXA: o nome da tela de
    ; baixa aparece ENTRE COLCHETES no título da raiz MDI, e com
    ; SetTitleMatchMode 2 o WinExist resolve para a raiz — o Ctrl+Q é processado
    ; pela child, então ativar a raiz não a fecha. É o mesmo motivo pelo qual a
    ; saída do FFCV (MV_WIN_FFCV_ANY) funciona. MV_WIN_MOVDOC_BAIXA continua
    ; correto para espera e clique na tela, e por isso não foi alterado.
    ; docs/analise-causa-raiz/04-remessa-protocolo-ctrl-q-nao-sai.md
    WinActivate WIN_MOVDOC_BAIXA
    Send "{Ctrl down}q{Ctrl up}"
    Send "{Ctrl down}q{Ctrl up}"

    stageStart := A_TickCount
    Notify("Garantindo FFCV...")
    if !MV_EnsureFFCV()
        return RP_Abort("Não foi possível acessar o FFCV.")
```

### 3.16 Relatório final — `:265-289`

```ahk
    MV_FecharUltimaTela(MV_WIN_FFCV_ANY, "FFCV")

    ; Avisos e pendências são seções separadas e de cores diferentes: uma conta
    ; devolvida é um AVISO (o MV decidiu isso, não é falha), enquanto pendência de
    ; convênio/setor é ERRO. O operador precisa da distinção para saber se precisa
    ; intervir.
    relatorio := "Remessa concluída com sucesso!`n`n" timingReport

    if (avisos.Length > 0)
        relatorio .= "`nAVISOS (" avisos.Length ") — contas devolvidas, não enviadas à remessa`n"
        relatorio .= "PROTOCOLO | CONTA | AVISO`n"
        for _, a in avisos
            relatorio .= "  [[aviso]]" a["protocolo"] " | " a["conta"] " | " a["descricao"] "[[/aviso]]`n"

    if (erros.Length > 0) {
        relatorio .= "`nPENDÊNCIAS (" erros.Length ")`n"
        relatorio .= "PROTOCOLO | CONTA | ERRO`n"
        for _, e in erros
            relatorio .= "  [[red]]" e["protocolo"] " | " e["conta"] " | " e["descricao"] "[[/red]]`n"
    }

    if (avisos.Length = 0 && erros.Length = 0)
        relatorio := "Remessa concluída com sucesso!`n`n" timingReport

    Done(relatorio)
```

---

## Globais

### Globais de app — `main.ahk:34-46`

| Global | Tipo | Papel na fase MOV DOC |
|---|---|---|
| `gRunning` | `false` | Bandeira de execução. `RunRemessaProtocolo` faz `global gRunning`; `MV_Abort` e `MV_AbortAuthenticationRequired` limpam. |
| `gWorkDir` | `""` | Usado só na fase XML (`<WorkDir>\XML`). Lido de `config.ini`, default `%USERPROFILE%\Documents\Praxis`. |
| `gScripts` | `Array` | Registro de scripts + params. **Duplicado** em `devSim()` (`ui/index.html`). Alterar id/label/tipo/obrigatorio/opcoes/default exige os dois. |
| `gController`, `gWebView`, `gMainGui` | — | Infra do WebView2. Não toca a fase MOV DOC. |
| `gIntegrityExpectedFiles`, `gIntegritySilentMode` | `Map`/`false` | Só no `--integrity-check`. |
| `gEmbeddedIndexHtmlBase64` | `""` | UI embarcada no executável. |

Globais consumidos pela fase MOV DOC: **`gRunning`** (só).

### `MV_*` — janelas e modais (`mv_session.ahk:19-51`)

| Constante | Valor | Uso no MOV DOC |
|---|---|---|
| `MV_WIN_MOVDOC_ANY` | `"Movimentação ahk_exe ifrun60.EXE"` | Ativa a raiz MDI antes do atalho e antes do `^q` |
| `MV_WIN_MOVDOC_BAIXA` | `"Protocolação de Baixa de Documentos ahk_exe ifrun60.EXE"` | Espera, clique e ativação da tela de baixa |
| `MV_WIN_MOVDOC` | alias de `MV_WIN_MOVDOC_ANY` | — |
| `MV_WIN_FFCV_ANY` | `"Faturamento ahk_exe ifrun60.EXE"` | `MV_EnsureFFCV`, saída final |
| `MV_WIN_IDENTIFICACAO` | `"Identificação ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"` | `MV_EnsureMovDoc` aborta se aparecer |
| `MV_FORMS_MODAL` | `"Forms ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"` | Base de `WIN_MOVDOC_POPUP` |
| `MV_MODAL_OK_CLASS` | `"Button1"` | OK do popup de fim da grid |
| `MV_WIN_MSG_USER` | `"Mensagem ao Usuário do MV 2000"` | FFCV, não MOV DOC |

**Armadilha do título MDI:** no título da raiz o nome da tela aparece **entre colchetes**
(`Movimentação de Documentos - [Protocolação de Baixa de Documentos - ...]`) e, com
`SetTitleMatchMode 2`, um `WinExist` que procure o nome da child resolve para a raiz. O `^q` é
processado pela child → ativar a raiz **não** fecha a baixa. Para **sair**, use a constante que
casa fora dos colchetes; para **esperar/clicar**, a que casa dentro está correta.

### `MV_*` — timings (`:126-137`, `:152-154`)

| Constante | Valor | Onde |
|---|---|---|
| `MV_POLL_MS` | 100 | sleep dos polls |
| `MV_TIMEOUT_LOAD` | 100 s | abrir tela/atalho/consulta |
| `MV_TIMEOUT_ACOE` | 100 s | esperar sumir de modal/ação assíncrona |
| `MV_DELAY_INPUT` | 100 ms | micro-settle genérico |
| `MV_MODULE_STABLE_MS` | 600 ms | estabilidade do módulo |
| `MV_TARGET_STABLE_MS` | 600 ms | estabilidade da tela alvo |
| `MV_FIELD_FOCUS_SETTLE_MS` | 100 ms | foco em campo |
| `MV_FIELD_CLEAR_SETTLE_MS` | 100 ms | limpeza de campo |
| `MV_KEY_SETTLE_MS` | 100 ms | após tecla → alias `RP_KEY_SETTLE_MS`, usado em toda a fase MOV DOC |
| `MV_FINAL_STABLE_MS` | 800 ms | fase final/XML |
| `MV_FINAL_ACTION_TIMEOUT_MS` | 30 000 ms | fase final/XML |
| `MV_XML_QUERY_MIN_WAIT_MS` | 1200 ms | consulta XML |

Prazo **nunca** por soma com `A_TickCount` (`A_TickCount` zera em ~49,7 dias). Sempre
`(A_TickCount - startedAt) >= t`.

### `MV_*` — atalhos (`:64-78`)

| Constante | Valor | Nota |
|---|---|---|
| `MV_TISS_ATALHO` | `{Alt down}lmm{Enter}{Alt up}` | FFCV |
| `MV_ENTREGA_REMESSAS_ALTALHO` | `{Alt down}l{e}{Alt up}` | Alt fica pressionado durante o `e` |
| `MV_SAIR_TELA_ATALHO` | `^q` | Ctrl+Q — **não** "corrigir" |

### Constantes locais do fluxo

| Constante | Valor | Papel |
|---|---|---|
| `WIN_MOVDOC_BAIXA` | `MV_WIN_MOVDOC_BAIXA` | título da tela |
| `WIN_MOVDOC_POPUP` | `Forms ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE` | modal genérico |
| `MOVDOC_PROTOCOLO_X/Y` | 21 / 106 | campo Protocolo (clique em x+40, y+10) |
| `MOVDOC_CONTA_X` | 252 | coluna Conta |
| `MOVDOC_CONVENIO_X` | 491 | coluna Convênio |
| `MOVDOC_GRID_ROWS_Y` | `[222, 245, 268, 291]` | 4 linhas visíveis |
| `MOVDOC_CHECK_DEVOLVIDO_CLASSES` | `["Button5","Button4","Button3","Button2"]` | linha 1→4 |
| `MOVDOC_CHECK_RECEBIDO_CLASSES` | `["Button9","Button8","Button7","Button6"]` | linha 1→4 |

Todas as coordenadas são **Client** (vêm de Window Spy/captura). Nunca introduzir coordenada
de tela. Fonte de `MOVDOC_CHECK_*`: confirmação do operador em 2026-10-01.

### Constantes do contrato de UI (`:1717-1728`)

```ahk
RP_Abort(msg) => MV_Abort(msg)

Notify(msg) => SendToUI(Map("type", "log", "message", msg))
Progress(v) {
    static lastProgress := ""
    normalized := Max(0, Min(100, Round(v)))
    if (lastProgress != "" && normalized = lastProgress)
        return
    lastProgress := normalized
    SendToUI(Map("type", "progress", "value", normalized))
}
Done(msg)    => SendToUI(Map("type", "done", "message", msg))
```

Saída só por esses quatro + abort do módulo. Sem `Gui`, `MsgBox`, `ToolTip` ou hotkey.

Fragmentos de classificação OCR (`:100-107`): `ERR_JA_DIGITADA`, `ERR_CONVENIO_DIFERENTE`,
`ERR_CONTA_ABERTA`, `ERR_CONTA_JA_EM_REMESSA`, `ERR_TIPO_DIFERENTE`. Modais do Oracle Forms
não expõem a mensagem por `WinGetText` — a leitura passa por OCR local
(`lib/FFCV_ErrorTemplates.ahk` + `lib/FFCV_ErrorReferences.json`).

---

## Contratos das funções `MV_*` usadas

| Função | Contrato |
|---|---|
| `MV_EnsureMovDoc()` | Ativa a raiz e espera estabilizar. Se `MV_WIN_IDENTIFICACAO` existir, aborta pedindo abertura manual. Não abre MOV DOC por atalho. |
| `MV_ActivateModule(moduleWin)` | Ativa o módulo e espera `MV_WaitWindowStable`. |
| `MV_WaitWindowStable(winTitle, stableMs, timeoutSecs)` | Espera janela existir e estabilizar. |
| `MV_Poll(condFn, timeoutSecs)` | Loop de condição, intervalo `MV_POLL_MS`. |
| `MV_PollMs(condFn, timeoutMs, intervalMs := 20)` | Igual, em ms. |
| `MV_ClickFirstControl(winTitle, classNN)` | Clique só por ClassNN — **não** degrada para coordenada. |
| `MV_ClickControlAt(winTitle, classNN, clientX, clientY, tolerance)` | ClassNN + ponto Client. |
| `MV_ClickBySpec(winTitle, classNN, x, y)` | ⚠️ Degrada para clique cego por coordenada e devolve `true` igual. Um ClassNN errado vira **ação errada sem erro**. Prefira `MV_ClickFirstControl`. |
| `MV_FecharUltimaTela(winTitle, rotulo)` | Fecha a última tela comparando **assinatura de tela** (inclui título), não contagem de controles. |
| `MV_ScreenSignature(winTitle)` / `MV_WaitTelaSaiu(...)` / `MV_WaitOracleSettled(...)` | Estabilidade **não** prova transição: o Forms troca de tela no mesmo HWND com contagem 1→1. |
| `MV_FormatDuration(ms)` | Log de tempos |
| `MV_Abort(msg)` | Limpa `gRunning` e manda `error` para a UI |
| `MV_ActiveModalTitle()` | Título do modal Forms ativo, ou `""` |

---

## Regras de segurança do fluxo

| Ponto | Comportamento |
|---|---|
| Checkbox ilegível | Abort `"Lote interrompido sem salvar"` — nunca segue com estado desconhecido |
| `MV_ClickBySpec` | Por isso a coleta usa `MV_ClickFirstControl` (sem coordenada) onde só o ClassNN importa |
| Conta devolvida | **aviso** amarelo, não erro — o MV decidiu, não é falha |
| Convênio divergente | **erro** vermelho — o operador precisa intervir |
| Todos devolvidos | Abort com a lista, sem relatório final |
| `SetTitleMatchMode 2` | Títulos de tela MDI casam dentro dos colchetes; cuidado ao escolher a constante |
| Sem `Sleep` fixo longo | Esperas por `MV_Poll`/`MV_WaitOracleSettled`, prazo por decorrido |
| `#Include` textual e transitivo | `mv_session.ahk` já vem incluído — **não** re-incluir |

### Referências

- `docs/analise-causa-raiz/04-remessa-protocolo-ctrl-q-nao-sai.md`
- `docs/analise-causa-raiz/05-remessa-protocolo-coluna-devolvido.md`
- `docs/analise-causa-raiz/06-sistematico-origem-das-constantes.md`

> Os dois primeiros são citados em comentário no código mas **não existem neste checkout**:
> `docs/analise-causa-raiz/` não está versionado. Não conte com eles para auditoria.