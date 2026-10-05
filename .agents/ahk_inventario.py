#!/usr/bin/env python3
"""Inventário somente-leitura de funções, constantes e includes de um projeto AutoHotkey v2.

Uso:
  ahk_inventario.py snapshot <raiz> [<raiz> ...] > antes.tsv
  ahk_inventario.py diff antes.tsv depois.tsv
  ahk_inventario.py includes <arquivo_de_entrada.ahk>

Nunca grava nos arquivos do projeto. Não cobre métodos dentro de `class`.
"""
import hashlib
import re
import sys
from pathlib import Path

FUNC_INLINE = re.compile(r"^([A-Za-z_]\w*)\((.*)\)\s*\{\s*$")
FUNC_ALLMAN = re.compile(r"^([A-Za-z_]\w*)\(([^)]*)\)\s*$")
FUNC_ARROW = re.compile(r"^([A-Za-z_]\w*)\((.*)\)\s*=>")
CONSTANT = re.compile(r"^((?:global\s+)?[A-Za-z_]\w*)\s*:=")
INCLUDE = re.compile(r"^\s*#Include(?:Again)?\s+(?:\*i\s+)?(.+?)\s*(?:;.*)?$", re.I)
IGNORED_PARTS = {"vendor", "32bit", "64bit"}
VENDORED_NAMES = {"JSON.ahk", "ComVar.ahk", "WebView2.ahk", "Promise.ahk"}


def digest(lines):
    text = "\n".join(line.rstrip() for line in lines)
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:10]


def read_lines(path):
    return path.read_text(encoding="utf-8-sig", errors="replace").splitlines()


def scan_file(path, root):
    lines = read_lines(path)
    rel = path.relative_to(root).as_posix()
    rows = []
    i = 0
    while i < len(lines):
        line = lines[i]
        arrow = FUNC_ARROW.match(line)
        inline = FUNC_INLINE.match(line)
        allman = FUNC_ALLMAN.match(line)
        starts_body = None
        if arrow:
            rows.append(("func", arrow.group(1), arrow.group(2).strip(), digest([line]), rel))
        elif inline:
            starts_body = (inline.group(1), inline.group(2).strip(), i)
        elif allman and i + 1 < len(lines) and lines[i + 1].strip() == "{":
            starts_body = (allman.group(1), allman.group(2).strip(), i)
            i += 1
        else:
            const = CONSTANT.match(line)
            if const:
                rows.append(("const", const.group(1).replace("global ", ""), "", digest([line]), rel))
        if starts_body:
            name, params, start = starts_body
            end = i + 1
            while end < len(lines) and not lines[end].startswith("}"):
                end += 1
            rows.append(("func", name, params, digest(lines[start : end + 1]), rel))
            i = end
        i += 1
    classes = sum(1 for line in lines if line.startswith("class "))
    return rows, classes


def project_files(roots):
    for root in roots:
        base = Path(root).resolve()
        if base.is_file():
            yield base, base.parent
            continue
        for path in sorted(base.rglob("*.ahk")):
            if IGNORED_PARTS & set(path.parts) or path.name in VENDORED_NAMES:
                continue
            yield path, base


def cmd_snapshot(roots):
    total_classes = 0
    for path, base in project_files(roots):
        rows, classes = scan_file(path, base)
        total_classes += classes
        for row in rows:
            print("\t".join(row))
    if total_classes:
        print(f"# AVISO: {total_classes} class(es) encontradas; métodos não são inventariados", file=sys.stderr)


def load(path):
    table = {}
    for line in read_lines(Path(path)):
        kind, name, params, digest_, origin = line.split("\t")
        table.setdefault((kind, name), []).append((params, digest_, origin))
    return table


def cmd_diff(before_path, after_path):
    before, after = load(before_path), load(after_path)
    problems = 0
    for key in sorted(before.keys() | after.keys()):
        old, new = before.get(key), after.get(key)
        label = f"{key[0]} {key[1]}"
        if old is None:
            print(f"ADICIONADO   {label}  ({new[0][2]})")
        elif new is None:
            print(f"REMOVIDO     {label}  ({old[0][2]})")
            problems += 1
        elif len(old) != len(new):
            print(f"DUPLICIDADE  {label}  definições: {len(old)} -> {len(new)}")
            problems += 1
        elif old[0][1] != new[0][1] or old[0][0] != new[0][0]:
            print(f"ALTERADO     {label}  ({new[0][2]})")
            problems += 1
        elif old[0][2] != new[0][2]:
            print(f"MOVIDO       {label}  {old[0][2]} -> {new[0][2]}")
    print(f"# itens que exigem atenção (removido/alterado/duplicado): {problems}", file=sys.stderr)
    return 1 if problems else 0


def resolve_include(raw, including_file, entry_dir):
    target = raw.replace("%A_ScriptDir%", str(entry_dir)).replace("%A_LineFile%\\..", str(including_file.parent))
    target = target.replace("\\", "/")
    if target.startswith("<"):
        return None, False
    candidates = [Path(target)] if Path(target).is_absolute() else [
        including_file.parent / target,
        entry_dir / target,
    ]
    for candidate in candidates:
        if candidate.exists():
            return candidate.resolve(), False
    generated = "build/generated" in target
    return None, generated


def cmd_includes(entry):
    entry_path = Path(entry).resolve()
    entry_dir = entry_path.parent
    pending, seen = [entry_path], set()
    missing = generated = 0
    while pending:
        current = pending.pop()
        if current in seen or current.is_dir():
            continue
        seen.add(current)
        for line in read_lines(current):
            match = INCLUDE.match(line)
            if not match:
                continue
            resolved, is_generated = resolve_include(match.group(1), current, entry_dir)
            if resolved is not None:
                pending.append(resolved)
            elif is_generated:
                generated += 1
            elif not match.group(1).startswith("<"):
                print(f"INCLUDE QUEBRADO  {current.name}:  {match.group(1)}")
                missing += 1
    print(f"# arquivos alcançados: {len(seen)} | gerados no build (não verificáveis aqui): {generated} | quebrados: {missing}", file=sys.stderr)
    return 1 if missing else 0


def main(argv):
    if len(argv) >= 3 and argv[1] == "snapshot":
        cmd_snapshot(argv[2:])
        return 0
    if len(argv) == 4 and argv[1] == "diff":
        return cmd_diff(argv[2], argv[3])
    if len(argv) == 3 and argv[1] == "includes":
        return cmd_includes(argv[2])
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
