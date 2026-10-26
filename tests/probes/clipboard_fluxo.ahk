; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Prova que o clipboard do usuario volta ao que era quando o fluxo de tela
; termina em erro fatal ou em pedido de parada.
;
; A prova morde no `finally` do proprio fluxo, nao na copia: cada duble de parte
; escreve no clipboard e lanca a excecao, como se o `^c` do MV ja tivesse
; acontecido e o passo seguinte tivesse falhado. A restauracao por copia tem
; prova propria em `tests/probes/controles.ahk:209-236`; aqui o que se mede e a
; segunda rede, a do fluxo.
;
; Nao e reproducao de bug: o codigo ja restaura hoje. E guarda de regressao.
; O vermelho se mede tirando `A_Clipboard := clipboardSalvo` do fluxo.

#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\fluxo.ahk
#Include ..\..\lib\telas\envio_documentos\fluxo.ahk

; O fluxo do Envio le esta global ao devolver a tela depois da impressao. O
; caso morre antes disso, mas a carga precisa resolver o nome.
IMPRESSAO_JANELA_ENVIO := "janela sintetica"

probe_marcador := A_Temp "\Praxis\clipboard_fluxo-" A_ScriptHwnd ".txt"
probe_clipboard_antes := ClipboardAll()
probe_texto_usuario := "clipboard do usuario - praxis"
probe_texto_mv := "conta copiada do mv"
probe_modo := ""
probe_escritas := 0

OnError(RegistrarFalhaProbe)

try {
    RodarCaso("Baixa", "fatal", () => BaixarProtocolo("1234567", false))
    RodarCaso("Baixa", "parada", () => BaixarProtocolo("1234567", false))
    RodarCaso("Envio", "fatal"
        , () => EnviarContasDocumentos(["123456"], "34", "356", "Ambulatorial", false, ""))
    RodarCaso("Envio", "parada"
        , () => EnviarContasDocumentos(["123456"], "34", "356", "Ambulatorial", false, ""))
    FileAppend("OK: clipboard_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    ; O handler restaura o clipboard antes de sair: `ExitApp` nao roda finally,
    ; e um probe que falha nao pode deixar o texto do MV com o usuario.
    RegistrarFalhaProbe(erro)
} finally {
    A_Clipboard := probe_clipboard_antes
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(0)

MsgBox("OK: clipboard_fluxo")
ExitApp(0)

RodarCaso(fluxo, modo, acao) {
    global probe_modo, probe_escritas, probe_texto_usuario
    probe_modo := modo
    probe_escritas := 0
    A_Clipboard := probe_texto_usuario

    if (modo = "parada" && !IniciarExecucao("clipboard_fluxo"))
        throw Error("Nao iniciou execucao para testar a parada do fluxo " fluxo)

    capturado := ""
    try acao.Call()
    catch ErroFatal {
        capturado := "fatal"
    }
    catch ParadaSolicitada {
        capturado := "parada"
    }

    if (modo = "parada")
        EncerrarExecucao(Configuracao.EstadoParado)

    if (capturado != modo)
        throw Error(fluxo ": o fluxo nao propagou a excecao " modo
            " (capturado: " (capturado = "" ? "nenhuma" : capturado) ")")
    ; Sem a escrita, o caso nao foi montado: o clipboard poderia estar intacto
    ; porque nada o tocou, e a guarda passaria sem provar nada.
    if (probe_escritas = 0)
        throw Error(fluxo ": o fluxo terminou sem a copia simulada, o caso nao foi montado")
    if (A_Clipboard != probe_texto_usuario)
        throw Error(fluxo ": clipboard nao restaurado depois de " modo
            ". Conteudo: " A_Clipboard)
}

; Primeiro passo de cada fluxo depois do snapshot do clipboard. Escreve o que o
; `^c` do MV deixaria e lanca a excecao que o fluxo tem de atravessar.
GarantirModulo(a, b, c, d) {
    global probe_modo, probe_texto_mv, probe_escritas
    A_Clipboard := probe_texto_mv
    probe_escritas += 1
    if (probe_modo = "parada") {
        if !MarcarParando()
            throw Error("O probe nao conseguiu marcar a parada")
        VerificarParada()
    }
    throw ErroFatal("Falha fatal simulada depois de copiar do MV", "GarantirModulo")
}

; Dublês das partes. Os fluxos nao chegam a chama-las: a excecao nasce no
; primeiro passo. Existem para o probe carregar sem as telas e sem os modulos.
ProtocoloBaixaValido(valor) {
    return true
}

ValidarEnvioDocumentos(contas, setorAtual, setorEnvio, tipo) {
}

RegistrarInicioFluxo(nome, detalhes := "") {
}

RegistrarFimFluxo(nome, duracaoMs, detalhes := "") {
}

Registrar(nivel, mensagem) {
}

AssinaturaTela(janela, campos := []) {
    return Map()
}

DescreverValorRecusado(valor) {
    return ""
}

AbrirTelaBaixa(janela) {
    return true
}

ConsultarProtocolo(janela, protocolo) {
    return true
}

ColetarGrid(janela, protocolo) {
    return Map()
}

PercorrerGrid(janela, protocolo, eventos) {
    return Map()
}

FinalizarBaixa(janela, protocolo, coleta, coletarContas, eventos) {
    return true
}

ModalAberto() {
    return false
}

FecharPopupFim() {
    return true
}

SairDaBaixa(janela, assinaturaAntes) {
    return true
}

AbrirTelaEnvio(janela) {
    return true
}

InformarSetor(janela, valor, imagem, rotulo) {
    return true
}

CaminhoImagemEnvio(nome) {
    return ""
}

MarcarCodigoBarras(janela) {
    return true
}

SelecionarTipo(janela, tipo) {
    return true
}

IrParaCampoConta(janela, imagem) {
    return true
}

EnviarContasNaTela(janela, contas, setorAtual, setorEnvio, tipo, eventos) {
    return true
}

ExcluirLinhaVazia(janela) {
    return true
}

SalvarEnvio(janela) {
    return true
}

LerProtocoloGerado(janela) {
    return ""
}

AcionarImpressaoRegistro(janela) {
    return true
}

ImprimirRelatorioEnvio(quantidadeCopias := "") {
    return Map("eventos", [])
}

RetomarTelaEnvio(janela, janelaImpressao) {
    return true
}

FecharTelaEnvio(janela, assinaturaAntes) {
    return true
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_clipboard_antes
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: clipboard_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    A_Clipboard := probe_clipboard_antes
    ExitApp(1)
}
