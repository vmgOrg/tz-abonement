#!/usr/bin/env python3
"""Проверка трассируемости требований раздела 4 ТЗ (АИС «Абонемент»).

Проверяются файлы tz/04-*.md. Строка требования — непустая, не
заголовочная строка, не «Раздел не заполнен.». В каждой строке
требования нужна хотя бы одна ссылка [SRC-NN, …] (NN — две цифры)
или [DEC-NNN] (NNN — три цифры); на каждый SRC-NN должен быть файл
sources/<NN>-* (любое расширение), на каждый DEC-NNN — decisions/DEC-NNN.md.

Вход — stdin: JSON Stop-хука; если stop_hook_active=true — вывод
{"status": "pass"} (защита от петли). Входных данных нет или stdin —
терминал — полный прогон. Вывод — одна строка JSON: {"status": "pass"} или
{"status": "block", "reason": "…"}; в reason — список замечаний
с именами файлов и номерами строк. Код выхода всегда 0.

Запуск из корня репозитория: python tools/check_trace.py
"""

from __future__ import annotations

import glob
import json
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
TZ_DIR = REPO_ROOT / "tz"
SRC_REF = re.compile(r"(?<!\w)SRC-(\d{2})(?!\d)")
DEC_REF = re.compile(r"(?<!\w)DEC-(\d{3})(?!\d)")
UNFILLED = "Раздел не заполнен."


def read_hook_input() -> dict | None:
    """Читает stdin: JSON Stop-хука или None (входных данных нет)."""
    if sys.stdin.isatty():
        return None
    data = sys.stdin.read()
    if not data.strip():
        return None
    try:
        parsed = json.loads(data)
    except ValueError:
        return None
    return parsed if isinstance(parsed, dict) else None


def rel(path: Path) -> str:
    return path.relative_to(REPO_ROOT).as_posix()


def check_file(path: Path) -> list[str]:
    """Проверяет один файл tz/04-*.md, возвращает список замечаний."""
    findings: list[str] = []
    missing_src: dict[str, int] = {}  # NN -> номер строки первого вхождения
    missing_dec: dict[str, int] = {}
    for line_no, raw in enumerate(path.read_text(encoding="utf-8-sig").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#") or line == UNFILLED:
            continue
        srcs = SRC_REF.findall(line)
        decs = DEC_REF.findall(line)
        if not srcs and not decs:
            findings.append(f"{rel(path)}:{line_no}: нет ссылки [SRC-NN, …] или [DEC-NNN]")
        for nn in srcs:
            if nn not in missing_src and not glob.glob(str(REPO_ROOT / "sources" / f"{nn}-*")):
                missing_src[nn] = line_no
        for nnn in decs:
            if nnn not in missing_dec and not (REPO_ROOT / "decisions" / f"DEC-{nnn}.md").is_file():
                missing_dec[nnn] = line_no
    for nn in sorted(missing_src):
        findings.append(
            f"{rel(path)}:{missing_src[nn]}: источник SRC-{nn} не найден (sources/{nn}-*)"
        )
    for nnn in sorted(missing_dec):
        findings.append(f"{rel(path)}:{missing_dec[nnn]}: решение DEC-{nnn} не найдено (decisions/DEC-{nnn}.md)")
    return findings


def run_checks() -> list[str]:
    findings: list[str] = []
    for path in sorted(TZ_DIR.glob("04-*.md")):
        findings.extend(check_file(path))
    return findings


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    hook_input = read_hook_input()
    if hook_input is not None and hook_input.get("stop_hook_active"):
        print(json.dumps({"status": "pass"}))
        return 0
    try:
        findings = run_checks()
    except Exception as exc:  # контракт хука: код 0, решение — в JSON
        findings = [f"ошибка проверки: {exc}"]
    if findings:
        print(json.dumps({"status": "block", "reason": "; ".join(findings)}, ensure_ascii=False))
    else:
        print(json.dumps({"status": "pass"}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
