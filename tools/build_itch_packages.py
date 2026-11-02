"""Package a verified local export for itch.io; does not upload or publish."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--label", choices=("19", "20", "21", "22"), default="19")
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[1]
    manifest = json.loads(Path(args.manifest).read_text(encoding="utf-8-sig"))
    if manifest["dirty_tracked"] or any(manifest["export_exit"].values()):
        raise ValueError("Export manifest is dirty or failed")
    files = [Path(item["path"]) for item in manifest["files"]]
    for item, path in zip(manifest["files"], files):
        if path.stat().st_size != item["bytes"] or digest(path) != item["sha256"]:
            raise ValueError(f"Export does not match manifest: {path.name}")
    output = Path(args.output).resolve()
    output.mkdir(parents=True, exist_ok=True)
    licenses = {
        "licenses/Godot.txt": repo / "assets/third_party_notices/GODOT_LICENSE.txt",
        "licenses/Kenney-Tiny-Town.txt": repo / "assets/vendor/kenney_tiny_town/source/License.txt",
        "licenses/Kenney-Tiny-Dungeon.txt": repo / "assets/vendor/kenney_tiny_dungeon/source/License.txt",
        "licenses/Pixelify-Sans.txt": repo / "assets/fonts/OFL.txt",
        "licenses/Atkinson-Hyperlegible.txt": repo / "assets/fonts/atkinson/OFL.txt",
        "licenses/ASSETS.md": repo / "assets/vendor/README.md",
    }
    receipts = []
    for platform in ("web", "windows"):
        entries = {path.name: path for path in files
                   if path.parent.name == platform and not path.name.endswith(".import")}
        entries.update(licenses)
        if platform == "web" and "index.html" not in entries:
            raise ValueError("Web ZIP requires index.html at root")
        if platform == "windows" and "MundoMomoi.exe" not in entries:
            raise ValueError("Windows executable missing")
        if len(entries) > 1000 or sum(p.stat().st_size for p in entries.values()) > 500_000_000:
            raise ValueError("Archive exceeds conservative itch HTML limits")
        if any(len(name) > 240 or path.stat().st_size > 200_000_000
               for name, path in entries.items()):
            raise ValueError("Individual file exceeds itch HTML limits")
        archive = output / f"MundoMomoi-{args.label}-{platform}.zip"
        with ZipFile(archive, "w", compression=ZIP_DEFLATED, compresslevel=6) as zipped:
            for name, path in sorted(entries.items()):
                zipped.write(path, name)
            control_text = ("El árbol dispara hacia donde apuntas; todos los guardianes atacan solos.\n"
                            "Selecciona un guardián con su retrato o Q/E para activar sus poderes.\n") if args.label in ("20", "21", "22") else (
                            "Defiende el árbol: toca o arrastra para apuntar; cambia de guardián con sus retratos o Q/E.\n")
            zipped.writestr("LEEME.txt", f"Mundo Momoi — prototipo {args.label}\n" + control_text +
                "Poderes: botones inferiores o 1/2. Emergencia: R. Pausa: espacio.\n"
                "Progreso local: no se transfiere automáticamente desde otro sitio o navegador.\n"
                "Balance y arte en desarrollo. Web móvil y teléfono físico pendientes de validación.\n"
                "Proyecto desarrollado con asistencia de IA; créditos de recursos en licenses/.\n"
                f"Fuente exportada: {manifest['head']}\n")
        with ZipFile(archive) as zipped:
            if zipped.testzip() is not None:
                raise ValueError("ZIP CRC check failed")
            names = zipped.namelist()
        receipts.append({"platform": platform, "path": str(archive),
                         "bytes": archive.stat().st_size, "sha256": digest(archive),
                         "entries": names})
    receipt = {"source_head": manifest["head"], "uploaded": False,
               "source_manifest": str(Path(args.manifest).resolve()), "packages": receipts}
    (output / "packages-manifest.json").write_text(json.dumps(receipt, indent=2), encoding="utf-8")
    print(json.dumps({"source_head": receipt["source_head"], "packages": [
        {k: r[k] for k in ("platform", "path", "bytes", "sha256")} for r in receipts]}, indent=2))


if __name__ == "__main__":
    main()
