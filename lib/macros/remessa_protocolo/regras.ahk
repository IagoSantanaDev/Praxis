; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Regras que so servem ao macro de remessa por protocolo: como se le a lista
; de protocolos do formulario, como o rotulo do tipo de conta vira a chave que a
; tela do FFCV entende, e como as contas da baixa se separam por convenio.
; Nenhuma tela do FFCV conhece nada disto.

; ─── O que muda por tipo ───────────────────────────────────────────────────
; A entrada que os dois macros do FFCV pedem — remessa unica, competencia e o
; par de datas —, a leitura dos itens por rotulo, o barramento do fechamento e a
; derivacao de categoria moram em lib\macros\regras_ffcv.ahk: sao as mesmas
; regras da mesma tela, e cada macro com a sua copia seria duas verdades para o
; FFCV. O que e deste macro — lista de protocolos, rotulo do tipo de conta,
; separacao por convenio e grupos de envio — continua aqui.
;
; ; ─── O tipo de conta ──────────────────────────────────────────────────────

; O rotulo e o que o operador le no formulario; a chave e a que a tela do FFCV
; valida e converte em codigo e em rotulo do combo. A lista de chaves e da tela,
; em FFCV_REMESSA_TIPO_CODIGO: o rotulo do formulario nao pode ser o rotulo do
; combo ("Hospitalar" x "Internamento"), entao o par fica aqui, como o par do
; macro de protocolacao. Toda chave declarada e conferida contra a tela, para
; um tipo novo na tela nao virar rotulo que o operador nunca ve.

RotulosTipoContaRemessa() {
    return Map(
        "ambulatorio", "Ambulatório",
        "emergencia", "Emergência",
        "internamento", "Internamento"
    )
}

ChaveTipoContaRemessa(rotulo) {
    rotulos := RotulosTipoContaRemessa()
    for chave, texto in rotulos {
        if (texto = rotulo)
            return chave
    }
    throw ValueError("Tipo de conta fora do contrato: " DescreverValorRecusado(rotulo)
        , "ChaveTipoContaRemessa", rotulo)
}

; Guarda de carregamento: toda chave que o formulario oferece precisa existir
; na tela, senao o macro aceita um tipo que a tela recusa no meio da remessa.
ConfirmarTiposConhecidosPelaTela() {
    for chave in RotulosTipoContaRemessa() {
        if !FFCV_REMESSA_TIPO_CODIGO.Has(chave)
            throw ErroFatal("O tipo de conta " chave " esta no formulario do macro de remessa "
                . "porem nao existe na tela de manutencao de remessa"
                , "ConfirmarTiposConhecidosPelaTela", chave)
    }
}

; ─── O que a baixa devolve ─────────────────────────────────────────────────
; Devolvida nao entra: ela ja voltou do atendimento, e mandar de novo seria
; trabalho duplicado. Do que sobra, o convenio com mais contas e o predominante e
; alimenta a tela; as contas dos outros convenios ficam de fora e viram item,
; porque quem decide o que fazer com elas e o operador, nao o macro.
; No empate fica o convenio que apareceu primeiro na coleta: a ordem da coleta e
; a ordem em que o operador leu os protocolos, e desempatar por ordem alfabetica
; seria inventar criterio que ninguem pediu.

ContasDaRemessa(linhas) {
    ; A ordem das chaves fica num Array proprio porque o Map do AutoHotkey v2
    ; nao itera na ordem de insercao: um Map com "9900"
    ; inserido antes de "7788" devolve "7788" primeiro. A contagem no Map e o
    ; criterio; quem desempata e a ordem em que o convenio apareceu na coleta.
    ordem := []
    contagem := Map()
    for linha in linhas {
        if linha["devolvido"] != 0
            continue
        convenio := linha["convenio"]
        if !contagem.Has(convenio) {
            contagem[convenio] := 0
            ordem.Push(convenio)
        }
        contagem[convenio] += 1
    }

    predominante := ""
    for convenio in ordem {
        if (predominante = "") || (contagem[convenio] > contagem[predominante])
            predominante := convenio
    }

    contas := []
    fora := []
    for linha in linhas {
        if linha["devolvido"] != 0
            continue
        if (linha["convenio"] = predominante)
            contas.Push(linha)
        else
            fora.Push(linha)
    }

    return Map(
        "convenio", predominante,
        "contas", contas,
        "fora", fora
    )
}

; Uma remessa por conta, por protocolo ou todas juntas: o que muda e quantas
; chamadas a tela da manutencao de remessa recebem, e nao o conteudo de cada uma.
; Com "uma por conta" cada conta e um grupo, e o convenio predominante do grupo
; e o da propria conta; com "uma por protocolo" cada protocolo e um grupo; sem
; nenhum, todos os protocolos viram um grupo so, na ordem digitada. O grupo e a
; unidade de tudo que vem depois: o convenio predominante e a remessa sao do
; grupo, nunca do macro inteiro.

GruposDeEnvio(porProtocolo, umaPorProtocolo, umaPorConta := false) {
    if umaPorConta
        return GruposPorConta(porProtocolo)

    if !umaPorProtocolo {
        protocolos := []
        linhas := []
        protocolosInfo := []
        for grupo in porProtocolo {
            protocolos.Push(grupo["protocolo"])
            for linha in grupo["linhas"]
                linhas.Push(linha)
            protocolosInfo.Push(Map("protocolo", grupo["protocolo"]
                , "devolvidas", grupo["devolvidas"], "eventos", grupo["eventos"]))
        }
        return [Map("protocolos", protocolos, "linhas", linhas
            , "protocolosInfo", protocolosInfo)]
    }

    grupos := []
    for grupo in porProtocolo
        grupos.Push(Map("protocolos", [grupo["protocolo"]], "linhas", grupo["linhas"]
            , "protocolosInfo", [Map("protocolo", grupo["protocolo"]
                , "devolvidas", grupo["devolvidas"], "eventos", grupo["eventos"])]))
    return grupos
}

; A grade pode repetir a conta em mais de uma linha, e cada conta vale uma
; remessa so; a repeticao vale dentro do protocolo, porque a mesma conta em dois
; protocolos digitados segue o caminho normal e a recusa dela vira item. Os avisos
; do protocolo (devolvidas e eventos) ficam no primeiro grupo dele, para nao se
; repetirem a cada conta.
GruposPorConta(porProtocolo) {
    grupos := []
    for grupo in porProtocolo {
        vistas := Map()
        primeiroDoProtocolo := true
        for linha in grupo["linhas"] {
            if (linha["devolvido"] != 0 || vistas.Has(linha["conta"]))
                continue
            vistas[linha["conta"]] := true
            info := primeiroDoProtocolo
                ? [Map("protocolo", grupo["protocolo"]
                    , "devolvidas", grupo["devolvidas"], "eventos", grupo["eventos"])]
                : []
            primeiroDoProtocolo := false
            grupos.Push(Map("protocolos", [grupo["protocolo"]], "linhas", [linha]
                , "protocolosInfo", info))
        }
    }
    return grupos
}

; ─── Política de fechamento da tela ─────────────────────────────────────────
; Fecha sempre com "um protocolo = uma remessa" ou "uma conta = uma remessa";
; sem os checkboxes, fecha só sem recusa que exige ação e com datas. A conta com
; exige ação barra o fechamento porque o operador precisa conferir a tela.
DeveFecharTelaDaRemessa(umaRemessaPorGrupo, datas, resultado) {
    if umaRemessaPorGrupo
        return true
    return FechamentoComDatasPermitido(datas, resultado)
}

FechamentoComDatasPermitido(datas, resultado) {
    if !datas["fechar"]
        return false
    for recusada in resultado["recusadas"] {
        recusa := RecusaDaConta(recusada["motivo"])
        if (recusa["nivel"] = Configuracao.NivelItemExigeAcao)
            return false
    }
    return true
}
