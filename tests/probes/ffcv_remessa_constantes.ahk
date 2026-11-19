#Requires AutoHotkey v2.0
#SingleInstance Force

; Prende os seletores medidos no Window Spy e o atalho validado na V2. Um
; ClassNN trocado aqui muda o que o MV recebe sem erro visivel, e o probe e o
; unico lugar que denuncia.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk

probe_marcador := A_Temp "\Praxis\ffcv_remessa_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (FFCV_REMESSA_ATALHO != "{Alt down}lm{Alt up}{Enter}")
        throw Error("Atalho divergem do valor validado na V2 (remessa_protocolo.ahk:747)")

    if (FFCV_REMESSA_BOTAO_SENTINELA != "Button10"
        || FFCV_REMESSA_BOTAO_INSERIR_POPUP != "Button12"
        || FFCV_REMESSA_BOTAO_INSERIR_TEXTO != "&1 - Inserir Conta"
        || FFCV_REMESSA_BOTAO_INSERIR != "Button10"
        || FFCV_REMESSA_BOTAO_DESVINCULAR != "Button9"
        || FFCV_REMESSA_BOTAO_CRIAR != "Button8"
        || FFCV_REMESSA_BOTAO_ABRIR != "Button4"
        || FFCV_REMESSA_BOTAO_ENTREGAR != "Button6"
        || FFCV_REMESSA_BOTAO_RELATORIO != "Button7"
        || FFCV_REMESSA_BOTAO_NOTA_FISCAL != "Button5")
        throw Error("Botoes do menu divergem dos valores aprovados")

    if (FFCV_REMESSA_TECLA_CONSULTA != "ui60Viewcore_W3219"
        || FFCV_REMESSA_TECLA_EXECUTA != "ui60Viewcore_W3224"
        || FFCV_REMESSA_TECLA_PROXIMO_BLOCO != "ui60Viewcore_W3213"
        || FFCV_REMESSA_TECLA_BLOCO_ANTERIOR != "ui60Viewcore_W3214"
        || FFCV_REMESSA_TECLA_EXCLUIR != "ui60Viewcore_W3217"
        || FFCV_REMESSA_TECLA_NOVA_REMESSA != "ui60Viewcore_W3220"
        || FFCV_REMESSA_TECLA_SALVAR != "ui60Viewcore_W3221"
        || FFCV_REMESSA_BOTAO_FECHAR != "ui60Viewcore_W329")
        throw Error("Atalhos de tecla divergem dos valores aprovados")

    if (FFCV_REMESSA_CAMPO_CONVENIO != "Edit1"
        || FFCV_REMESSA_CAMPO_COMPETENCIA != "Edit3"
        || FFCV_REMESSA_CAMPO_DATA_SEM_COMPETENCIA != "Edit2"
        || FFCV_REMESSA_CAMPO_DATA_COM_COMPETENCIA != "Edit3"
        || FFCV_REMESSA_CAMPO_TIPO_SEM_COMPETENCIA != "Edit3"
        || FFCV_REMESSA_CAMPO_TIPO_COM_COMPETENCIA != "Edit4")
        throw Error("Campos de competencia, data e tipo divergem dos valores aprovados")

    ; As quatro combinacoes do campo de conta nao podem repetir: duas delas ja
    ; coincidem com os campos de data, e a deduplicacao errada manda o texto da
    ; conta para o campo errado.
    if (FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_SEM_COMPETENCIA != "Edit2"
        || FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_COM_COMPETENCIA != "Edit3"
        || FFCV_REMESSA_CAMPO_CONTA_NOVA_SEM_COMPETENCIA != "Edit3"
        || FFCV_REMESSA_CAMPO_CONTA_NOVA_COM_COMPETENCIA != "Edit4")
        throw Error("Campos de conta divergem dos valores aprovados")

    if (FFCV_REMESSA_TABS_COMPETENCIA != 2
        || FFCV_REMESSA_TABS_TIPO != 3)
        throw Error("Quantidade de Tabs divergem dos valores aprovados")

    ; O formulario de fatura nova reaproveita o mesmo Edit3 em cada pergunta
    ; (Para criar nova competencia:13-19).
    if (FFCV_REMESSA_CAMPO_FATURA != "Edit3"
        || FFCV_REMESSA_TABS_COMPETENCIA != 2
        || FFCV_REMESSA_TABS_FATURA != 1)
        throw Error("Campos do formulario de fatura nova divergem dos valores aprovados")

    ; A remessa que nasce com a competencia nova e a primeira da grade: mesma
    ; coluna da celula conhecida, altura menor (Para criar nova competencia:27).
    if (FFCV_REMESSA_CELULA_COMPETENCIA_CRIADA_X != 16
        || FFCV_REMESSA_CELULA_COMPETENCIA_CRIADA_Y != 173)
        throw Error("Celula da remessa nova diverge do valor aprovado")

    ; O mes por extenso vai com acento para a Descricao da Fatura, e os doze
    ; meses precisam estar todos la: mes sem nome nao vira descricao vazia.
    if (FFCV_REMESSA_MESES.Count != 12
        || FFCV_REMESSA_MESES["03"] != "MARÇO"
        || FFCV_REMESSA_MESES["11"] != "NOVEMBRO"
        || FFCV_REMESSA_MESES["01"] != "JANEIRO"
        || FFCV_REMESSA_MESES["12"] != "DEZEMBRO")
        throw Error("Meses por extenso divergem dos valores aprovados")

    if (FFCV_REMESSA_COMBO_BARCODE != "ComboBox2"
        || FFCV_REMESSA_COMBO_TIPO != "ComboBox1"
        || FFCV_REMESSA_POPUP_CONFIRMAR != "Button2"
        || FFCV_REMESSA_POPUP_RETORNA != "Button1"
        || FFCV_REMESSA_COMBO_BARCODE_TEXTO != "3 OF 9 BARCODE")
        throw Error("Controles do popup de conta divergem dos valores aprovados")

    if (FFCV_REMESSA_TIPO_CODIGO.Count != 3
        || FFCV_REMESSA_TIPO_CODIGO["emergencia"] != "1"
        || FFCV_REMESSA_TIPO_CODIGO["internamento"] != "2"
        || FFCV_REMESSA_TIPO_CODIGO["ambulatorio"] != "3")
        throw Error("Codigo de tipo de conta diverge dos valores da V2 (remessa_protocolo.ahk:794-801)")

    if (FFCV_REMESSA_TIPO_COMBO["emergencia"] != "Ambulatorial"
        || FFCV_REMESSA_TIPO_COMBO["ambulatorio"] != "Ambulatorial"
        || FFCV_REMESSA_TIPO_COMBO["internamento"] != "Hospitalar")
        throw Error("Rotulo do combo diverge dos valores aprovados")

    if (FFCV_REMESSA_CELULA_REMESSA_X != 16
        || FFCV_REMESSA_CELULA_REMESSA_Y != 196)
        throw Error("Celula do numero da remessa diverge do valor aprovado")


    if (Configuracao.AusenciaEstavelMs != 200
        || FFCV_REMESSA_REENVIO_CAMPO_VAZIO != 1)
        throw Error("Ausencia estavel e reenvio divergem dos valores aprovados")

    if (FFCV_REMESSA_CONTA_PRONTO_MIN_MS != 180
        || FFCV_REMESSA_CONTA_ESTAVEL_MS != 100
        || FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS != 100)
        throw Error("Tempos do desfecho da conta divergem dos valores da V2 (remessa_protocolo.ahk:120-123)")

    if (FFCV_REMESSA_DESVINCULAR_TETO != 100)
        throw Error("Teto de desvincular diverge do roteiro (Para fluxo de ffcv para desvincular.txt:97)")

    FileAppend("OK: ffcv_remessa_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: ffcv_remessa_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: ffcv_remessa_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
