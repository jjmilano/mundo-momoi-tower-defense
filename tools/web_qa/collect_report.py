#!/usr/bin/env python3
"""Consolida los reportes JSON del harness web en un único report.json de evidencia.

Uso:
  python tools/web_qa/collect_report.py --out evidence/iteracion-24/web/report.json \
      work/iter24/web/flow393 work/iter24/web/320 work/iter24/web/844 ...

Busca `*.report.json` en cada directorio indicado y arma:
  - build: datos del export (--build-dir, opcional)
  - scenarios: resumen por escenario (viewport, ok, pasos, capturas, errores)
  - coverage: matriz idioma × tamaño × pasos verificados (según los nombres de captura)
  - blocking_errors: consola/errores de página/red que no son ruido conocido
  - findings: hallazgos priorizados (--findings archivo.json, opcional)

El formato de nombres de captura debe ser `<lang>-<size>-<paso>.png`, por ejemplo
`web-es-393x844-00-hub.png`.
"""

from __future__ import annotations

import argparse
import glob
import hashlib
import json
import os
import re
import sys
from datetime import datetime, timezone

KNOWN_CONSOLE_NOISE = [
    re.compile(r"^\s*Godot Engine v[\d.]+\.stable\.official"),
    re.compile(r"^\s*OpenGL API ", re.IGNORECASE),
    re.compile(r"^\s*Build configuration: Emscripten", re.IGNORECASE),
    re.compile(r"GL Driver Message \(OpenGL, Performance, GL_CLOSE_PATH_NV, High\): GPU stall due to ReadPixels"),
]

SHOT_RE = re.compile(r"^web-(?P<lang>es|en)-(?P<size>\d{3,4}x\d{3,4})-(?P<step>[a-z0-9-]+)\.png$", re.IGNORECASE)


def is_noise(text: str) -> bool:
    return any(pattern.search(text) for pattern in KNOWN_CONSOLE_NOISE)


def read_build(build_dir: str | None) -> dict:
    if not build_dir:
        return {}
    manifest = os.path.join(build_dir, "MANIFEST.json")
    data: dict = {"dir": os.path.normpath(build_dir)}
    raw: dict = {}
    if os.path.isfile(manifest):
        with open(manifest, "rb") as handle:
            data["manifest_sha256"] = hashlib.sha256(handle.read()).hexdigest()
        with open(manifest, encoding="utf-8") as handle:
            raw = json.load(handle)
        data["manifest"] = {
            key: raw.get(key)
            for key in ("generated_at", "commit", "commit_subject", "branch", "tracked_dirty_count", "godot")
            if key in raw
        }
    web_dir = os.path.join(build_dir, "web")
    files = []
    manifest_hashes = {
        entry.get("name"): entry.get("sha256")
        for entry in (raw.get("exports", {}).get("web", {}).get("files") or [])
    }
    if os.path.isdir(web_dir):
        for name in sorted(os.listdir(web_dir)):
            full = os.path.join(web_dir, name)
            if os.path.isfile(full):
                files.append(
                    {
                        "name": name,
                        "bytes": os.path.getsize(full),
                        "mtime": datetime.fromtimestamp(os.path.getmtime(full)).isoformat(timespec="seconds"),
                        "sha256": manifest_hashes.get(name),
                    }
                )
    data["files"] = files
    data["total_bytes"] = sum(entry["bytes"] for entry in files)
    return data


def summarize_report(path: str) -> dict:
    with open(path, encoding="utf-8") as handle:
        report = json.load(handle)
    steps = report.get("steps") or []
    ok_steps = [step for step in steps if step.get("ok", True)]
    failed_steps = [step for step in steps if not step.get("ok", True)]
    console = report.get("console") or []
    blocking_console = [
        entry
        for entry in console
        if entry.get("type") in ("error", "assert") and not is_noise(entry.get("text", ""))
    ]
    errors = []
    for entry in report.get("pageerrors") or []:
        errors.append({"kind": "pageerror", "message": entry.get("message", "")})
    for entry in report.get("requestfailures") or []:
        errors.append({"kind": "requestfailed", "url": entry.get("url", ""), "error": entry.get("error", "")})
    for entry in blocking_console:
        errors.append({"kind": "console", "type": entry.get("type"), "text": entry.get("text", "")})
    screenshots = [os.path.basename(item.get("file", item.get("name", ""))) for item in report.get("screenshots") or []]
    return {
        "report": os.path.normpath(path),
        "name": report.get("name"),
        "prefix": report.get("prefix"),
        "url": report.get("url"),
        "viewport": report.get("viewport"),
        "started_at": report.get("started_at"),
        "finished_at": report.get("finished_at"),
        "ok": report.get("ok"),
        "steps_total": len(steps),
        "steps_ok": len(ok_steps),
        "steps_failed": [
            {"type": step.get("type"), "name": step.get("name"), "error": step.get("error")}
            for step in failed_steps
        ],
        "screenshots": screenshots,
        "evals": report.get("evals") or {},
        "errors": errors,
    }


def build_coverage(scenarios: list[dict]) -> dict:
    coverage: dict = {}
    for scenario in scenarios:
        for shot in scenario["screenshots"]:
            match = SHOT_RE.match(shot)
            if not match:
                continue
            lang = match.group("lang").lower()
            size = match.group("size").lower()
            step = match.group("step")
            coverage.setdefault(lang, {}).setdefault(size, [])
            if step not in coverage[lang][size]:
                coverage[lang][size].append(step)
    for lang in coverage:
        for size in coverage[lang]:
            coverage[lang][size].sort()
    return coverage


def gather(find_dirs: list[str]) -> list[str]:
    paths: list[str] = []
    for directory in find_dirs:
        if os.path.isfile(directory) and directory.endswith(".report.json"):
            paths.append(directory)
        else:
            paths.extend(glob.glob(os.path.join(directory, "*.report.json")))
    seen: set[str] = set()
    unique: list[str] = []
    for path in sorted(paths):
        normalized = os.path.normpath(path)
        if normalized not in seen:
            seen.add(normalized)
            unique.append(normalized)
    return unique


def main() -> int:
    parser = argparse.ArgumentParser(description="Consolida reportes de QA web")
    parser.add_argument("dirs", nargs="+", help="directorios con *.report.json")
    parser.add_argument("--out", required=True, help="ruta del report.json consolidado")
    parser.add_argument("--build-dir", default=None, help="directorio del export web (opcional)")
    parser.add_argument("--findings", default=None, help="JSON con hallazgos priorizados (opcional)")
    parser.add_argument("--note", default=None, help="nota libre para el reporte")
    args = parser.parse_args()

    paths = gather(args.dirs)
    if not paths:
        print("No se encontraron *.report.json en las rutas indicadas", file=sys.stderr)
        return 1
    scenarios = [summarize_report(path) for path in paths]
    failures = [scenario for scenario in scenarios if not scenario["ok"] or scenario["steps_failed"] or scenario["errors"]]
    output = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "build": read_build(args.build_dir),
        "note": args.note,
        "summary": {
            "scenarios": len(scenarios),
            "scenarios_ok": sum(1 for scenario in scenarios if scenario["ok"]),
            "scenarios_with_errors": len(failures),
            "blocking_console_errors": sum(
                1 for scenario in scenarios for error in scenario["errors"] if error["kind"] in ("console", "pageerror")
            ),
            "request_failures": sum(
                1 for scenario in scenarios for error in scenario["errors"] if error["kind"] == "requestfailed"
            ),
        },
        "coverage": build_coverage(scenarios),
        "scenarios": scenarios,
        "findings": [],
    }
    if args.findings:
        with open(args.findings, encoding="utf-8") as handle:
            findings = json.load(handle)
        output["findings"] = findings if isinstance(findings, list) else findings.get("findings", [])
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(output, handle, ensure_ascii=False, indent=2)
    print(f"reporte consolidado: {args.out}")
    print(f"escenarios: {output['summary']['scenarios']} (ok={output['summary']['scenarios_ok']})")
    for scenario in scenarios:
        state = "OK " if scenario["ok"] and not scenario["errors"] else "REV"
        print(f"  {state} {scenario['name']} ({scenario['steps_ok']}/{scenario['steps_total']} pasos)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
