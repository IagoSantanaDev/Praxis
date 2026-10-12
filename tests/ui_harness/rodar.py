"""Harness de comportamento da interface.

Prova o que `tests/checks/ui_contrato.py` nao prova: aquele confere nome e
existencia das guardas, nunca comportamento. Aqui o `lib/ui/index.html` de
producao e carregado num Chrome headless com `tests/ui_harness/driver.js`
injetado antes do `</body>`, o driver alimenta a tela pelas mesmas mensagens que
o AutoHotkey mandaria e afirma sobre o que a tela fez. O resultado volta num
`<pre id="__harness__">` lido do `--dump-dom`.

O `index.html` de producao nao e alterado: o runner monta um HTML temporario
com ele mais o driver e joga fora no fim.

Chrome ausente e AVISO, nao falha: e o mesmo tratamento que o gate da interface
da a `node` ausente. Nao sendo possivel rodar, nenhum passo foi reprovado — e
isso precisa ficar escrito na saida, senao "OK" parece prova.

Uso: python tests/ui_harness/rodar.py
Sai com 0 se todas as assercoes passarem, 1 se alguma falhar ou se o Chrome nao
devolver o resultado, e 2 se nao houver navegador para rodar. O codigo 2 existe
porque o 0 nao distingue "provado" de "nao foi possivel provar", e quem chama
(`tests/checks/ui_contrato.py`) precisa saber a diferença sem ler a saida.
"""

import html
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parents[2]
ALVO = RAIZ / "lib/ui/index.html"
DRIVER = pathlib.Path(__file__).resolve().parent / "driver.js"

# Medido em 2026-10-09: `--virtual-time-budget` avanca o relogio virtual do
# Chrome, entao os setTimeout do driver disparam mesmo com o orcamento curto.
ORCAMENTO_VIRTUAL_MS = "8000"

# Chrome nao usa `Run`, e cada instalacao responde a um caminho proprio.
CHROMES = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
]


def achar_chrome() -> str | None:
    achado = shutil.which("chrome") or shutil.which("msedge")
    if achado:
        return achado
    for caminho in CHROMES:
        if pathlib.Path(caminho).exists():
            return caminho
    return None


def montar_html(driver: str) -> str:
    """Devolve o `index.html` de producao com o driver injetado antes do `</body>`.

    O driver entra depois do `<script>` de producao de proposito: e nesse
    escopo global que `ahk`, `CONTRATO`, `current`, `running` e as funcoes de
    tela estao declarados, e o driver precisa alcanca-los.
    """
    pagina = ALVO.read_text(encoding="utf-8")
    if "</body>" not in pagina:
        raise SystemExit(f"ERRO: {ALVO} nao tem </body>; o driver nao tem onde entrar.")
    bloco = "<script>\n" + driver + "\n</script>\n</body>"
    return pagina.replace("</body>", bloco)


def extrair_resultado(dom: str) -> dict:
    """Le o JSON do `<pre id="__harness__">` que o driver deixou no DOM.

    Ancorar na última ocorrência é o que funciona: o id também aparece no
    comentário de cabeçalho e no corpo do driver, que vão embutidos no
    `<script>` do HTML temporário. Um `re.findall` casaria o comentário com o
    `</pre>` do elemento de verdade e devolveria o JavaScript, não o JSON.
    """
    marca = '<pre id="__harness__">'
    inicio = dom.rfind(marca)
    if inicio == -1:
        raise SystemExit(
            "ERRO: o driver nao publicou <pre id=\"__harness__\">. "
            "O Chrome pode ter parado antes do setTimeout do driver."
        )
    corpo = dom[inicio + len(marca):]
    fim = corpo.find("</pre>")
    if fim == -1:
        raise SystemExit("ERRO: o <pre> do harness foi aberto mas nao fechado no DOM.")
    return json.loads(html.unescape(corpo[:fim]))


def main() -> int:
    if not ALVO.exists():
        print(f"ERRO: {ALVO} nao existe.")
        return 1
    if not DRIVER.exists():
        print(f"ERRO: {DRIVER} nao existe.")
        return 1

    chrome = achar_chrome()
    if chrome is None:
        print("AVISO: Chrome/Edge ausente; o comportamento da interface nao foi provado.")
        return 2

    pagina = montar_html(DRIVER.read_text(encoding="utf-8"))

    # O `--dump-dom` nao passa por pipe de forma confiavel nesta maquina: a saida
    # chega vazia. Redirecionar para arquivo e a unica leitura verificada.
    with tempfile.TemporaryDirectory() as pasta:
        html_temporario = pathlib.Path(pasta) / "harness.html"
        dom_saida = pathlib.Path(pasta) / "dom.txt"
        html_temporario.write_text(pagina, encoding="utf-8")

        with dom_saida.open("w", encoding="utf-8", errors="replace") as saida:
                    subprocess.run(
                        [
                            chrome,
                            "--headless=new",
                            "--disable-gpu",
                            "--no-sandbox",
                            f"--virtual-time-budget={ORCAMENTO_VIRTUAL_MS}",
                            "--dump-dom",
                            f"--user-data-dir={pasta}/perfil",
                            html_temporario.as_uri(),
                        ],
                            stdout=saida,
                            stderr=subprocess.DEVNULL,
                            timeout=120,
                    )

        if not dom_saida.exists():
            print("ERRO: o Chrome nao produziu saida.")
            return 1
        resultado = extrair_resultado(dom_saida.read_text(encoding="utf-8", errors="replace"))

    passos = resultado.get("passos", [])
    for passo in passos:
        if passo.get("ok"):
            print(f"OK: {passo['nome']}")
        else:
            print(f"ERRO: {passo['nome']}")
            if passo.get("detalhe"):
                print(f"      {passo['detalhe']}")

    falhas = resultado.get("falhas", 0)
    print(f"{len(passos) - falhas}/{len(passos)} assercoes OK.")
    print("FALHOU" if falhas else "OK")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())