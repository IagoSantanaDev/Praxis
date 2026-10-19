r"""Gate do encapsulamento dos mapas de estado global.

Para cada mapa de estado mutável do projeto, exige que nenhum arquivo de `lib/`
**fora do arquivo que o declara** mencione o identificador. Quem precisa do
estado chama o acesso que o dono expõe.

Os três mapas com estado do projeto são `estado_execucao`
(`lib/base/execucao/estado.ahk`), `registro_execucao`
(`lib/base/execucao/registro.ahk`) e `encerramento_praxis`
(`lib/infra/encerramento.ahk`).

O defeito que este gate existe para pegar é **furo de encapsulamento**, medido em
2026-10-18 no item 16 da auditoria ("estado em Map global"). A contagem mostrou
47 acessos diretos a chave, **45 deles dentro do arquivo dono**: `estado_execucao`
(18) e `encerramento_praxis` (10) eram 100% encapsulados, e `registro_execucao`
vazava em exatamente dois lugares, ambos em `encerramento.ahk` (o `indisponivel`
lido por `FinalizarMacro` e o `caminho` lido por `EncerrarPraxis`).

Por que vazamento de chave é defeito e não estilo: medido em 2.0.30, `Map["chave"]`
com chave ausente **não devolve vazio, lança `UnsetItemError`**. Então um renome de
chave no dono não degrada em silêncio — ele joga a exceção nos consumidores, e um
deles é o handler de `OnExit`, onde a exceção impede a última linha do log de ser
gravada. Medido: `LANCOU UnsetItemError: Item has no value.`

**Escopo.** Só `lib/`. Os probes **continuam** montando e lendo o estado direto
(`tests/probes/encerramento.ahk` tem 20 acessos, `ponte_ui.ahk` tem 6), porque
montar estado é justamente o que um probe faz, e uma função de acesso só de
leitura não prepara cenário. Cobrar o probe aqui seria cobrar o teste por usar o
padrão que ele existe para exercitar. Comentário também não conta: código
comentado não executa, e o corte é o mesmo de `prazos_decorrido.py` — o que evitou
que o parágrafo que **documenta** os três mapas reprovasse o gate que os cobra.

**O que este gate não prova.** Ele prova que o identificador não aparece fora do
dono, não que o dono esteja completo: um mapa cujas funções esquecem de gravar uma
chave passa. E ele vale para os mapas que declara — um estado novo global criado
sem entrar na lista passa sem ser conferido, e a lista está no topo deste arquivo.

Sai com 1 se algum arquivo de `lib/` além do dono mencionar um mapa de estado; 0
se nenhum.

Uso: python tests/checks/estado_global.py
"""

import pathlib
import re
import sys

sys.dont_write_bytecode = True

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
LIB = REPO / "lib"

# Mapa -> arquivo que o declara. A lista é o escopo do gate: um mapa novo entra
# aqui quando nasce com estado mutavel.
DONOS = {
    "estado_execucao": "base/execucao/estado.ahk",
    "registro_execucao": "base/execucao/registro.ahk",
    "encerramento_praxis": "infra/encerramento.ahk",
}

# Identificador solto: nao casa `meu_estado_execucao_auxiliar` nem `xestado`.
IDENTIFICADOR = r"(?<![\w]){}(?![\w])"


def arquivos_de_lib():
    return sorted(LIB.rglob("*.ahk"))


def main():
    faltando = [dono for dono in DONOS.values() if not (LIB / dono).exists()]
    if faltando:
        for dono in faltando:
            print(f"ERRO: dono declarado {dono} nao existe em lib/.")
        return 1

    erros = 0
    for mapa, dono in sorted(DONOS.items()):
        padrao = re.compile(IDENTIFICADOR.format(mapa))
        fora = []
        for caminho in arquivos_de_lib():
            if caminho == LIB / dono:
                continue
            for numero, linha in enumerate(
                    caminho.read_text(encoding="utf-8").splitlines(), 1):
                # Comentario nao e acesso: o mesmo corte de `prazos_decorrido.py`,
                # e pelo mesmo motivo — codigo comentado nao executa.
                achado = padrao.search(linha.split(";", 1)[0])
                if achado:
                    fora.append(f"{caminho.relative_to(REPO)}:{numero}")
        if not fora:
            continue
        erros += 1
        onde = ", ".join(fora)
        print(f"ERRO: {mapa} e declarado em {dono} e aparece fora dele em "
              f"{onde}. Use o acesso que o dono expoe.")

    print(f"{len(DONOS)} mapa(s) de estado global: "
          f"{len(DONOS) - erros} encapsulado(s), {erros} com furo.")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())
