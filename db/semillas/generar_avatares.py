"""Genera los avatares de las cuentas de la demo con tono de piel y ropa de color (se corre una vez y se guardan).

    uv run python db/semillas/generar_avatares.py

Cada avatar es el mismo personaje de DiceBear "notionists" (CC0) que antes, con la misma semilla y el mismo fondo;
lo único que cambia es que la cara, las manos y la ropa dejan de ser blancas. Los colores salen del nombre de
usuario (siempre los mismos para cada cuenta) y no dicen nada de la persona; la ropa nunca repite el fondo.

Los PNG quedan en db/semillas/avatares/ y demo.py los usa al sembrar, sin internet ni Chrome. Este script sí
necesita internet (para pedir el SVG) y Chrome (para pasarlo a PNG), por eso se corre una sola vez.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import httpx

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "src"))
from app.db import connect  # noqa: E402

CARPETA = Path(__file__).resolve().parent / "avatares"
SVG = "https://api.dicebear.com/9.x/notionists/svg?seed={}&size=400&backgroundColor=f2c24f,5a8fc1,7aab6e,4ea6a4,7d9bb3"
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
# Los mismos de las personitas de las comunidades (web/src/paginas/Comunidades.tsx).
PIELES = ["#f7dcc2", "#edc39c", "#d9a273", "#bb7d52", "#93603b", "#6e4429"]
ROPAS = ["#f2c24f", "#5a8fc1", "#7aab6e", "#4ea6a4", "#7d9bb3", "#e07a5f", "#b58bd6", "#e8a0a8", "#8cc7e8", "#f4f1ea"]
# Diez fondos apagados (los mismos de web/src/componentes/Avatar.tsx). El fondo lo elige este script, no DiceBear,
# para tener más variedad sin cambiar la cara de nadie.
FONDOS = ["#f2c24f", "#5a8fc1", "#7aab6e", "#4ea6a4", "#7d9bb3", "#e07a5f", "#b58bd6", "#e8a0a8", "#8cc7e8", "#c9a56b"]
# Grupos del SVG de notionists: cabeza y cuello, cuerpo (ropa) y manos.
GRUPOS = {"531 487": "piel", "178 1057": "ropa", "0 559": "piel"}


def numeros(semilla: str):
    """FNV-1a con mezcla final, y luego un generador simple: la misma semilla da siempre los mismos números."""
    h = 2166136261
    for ch in semilla:
        h = ((h ^ ord(ch)) * 16777619) & 0xFFFFFFFF
    while True:
        h = (h * 1664525 + 1013904223) & 0xFFFFFFFF
        yield h >> 8


def colorear(svg: str, usuario: str) -> str:
    azar = numeros(usuario)
    fondo = FONDOS[next(azar) % len(FONDOS)]
    svg = re.sub(r'<rect fill="#[0-9a-fA-F]{6}"', f'<rect fill="{fondo}"', svg, count=1)
    piel = PIELES[next(azar) % len(PIELES)]
    ropas = [r for r in ROPAS if r != fondo]
    colores = {"piel": piel, "ropa": ropas[next(azar) % len(ropas)]}
    partes = re.split(r'(<g transform="translate\([^)]*\)">)', svg)
    for i in range(1, len(partes), 2):
        lugar = GRUPOS.get(re.search(r"translate\(([^)]*)\)", partes[i]).group(1))
        if lugar:
            partes[i + 1] = partes[i + 1].replace('fill="#fff"', f'fill="{colores[lugar]}"')
    return "".join(partes)


def a_png(svg: str, destino: Path) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        origen = Path(tmp) / "avatar.svg"
        origen.write_text(svg, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--screenshot={destino}",
                        "--window-size=400,400", origen.as_uri()], check=True, capture_output=True, timeout=60)


def main() -> int:
    if not Path(CHROME).exists():
        print(f"No encuentro Chrome en {CHROME}. Indica la ruta con la variable CHROME.")
        return 1
    CARPETA.mkdir(exist_ok=True)
    with connect() as conn:
        usuarios = [u for (u,) in conn.execute(
            "SELECT nombre_usuario FROM social.usuario WHERE correo LIKE '%%@demo.parrhesia.local' ORDER BY 1")]
    with httpx.Client(timeout=20) as http:
        for usuario in usuarios:
            svg = http.get(SVG.format(usuario)).raise_for_status().text
            a_png(colorear(svg, usuario), CARPETA / f"{usuario}.png")
            print(f"  {usuario}.png")
    print(f"{len(usuarios)} avatares en {CARPETA.relative_to(RAIZ)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
