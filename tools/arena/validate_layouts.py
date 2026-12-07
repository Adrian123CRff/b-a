"""Valida los mapas de arena de data/arenas/*.tres sin abrir Godot.

Uso:  python tools/arena/validate_layouts.py
Comprueba: filas del mismo ancho, simbolos conocidos, borde cerrado,
spawns de ambos equipos, simetria rotacional (justo para 1v1) y que un
cuerpo de 2x2 tiles pueda ir de cada spawn a todos los demas.
Las reglas de simbolos deben coincidir con scripts/arena/ArenaMap.gd.
"""
import re
import sys
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WALKABLE = set(".,+=gAB")
SOLID = set("#o*L_")
KNOWN = WALKABLE | SOLID
SWAP = {"A": "B", "B": "A"}


def load_rows(path):
    text = path.read_text(encoding="utf-8")
    m = re.search(r"rows = PackedStringArray\((.*?)\)\n", text, re.S)
    if not m:
        raise ValueError("sin 'rows'")
    return re.findall(r'"([^"]*)"', m.group(1))


def check(rows):
    errors = []
    h = len(rows)
    w = len(rows[0]) if rows else 0
    if h < 8 or w < 8:
        return ["mapa demasiado pequeno"]
    for r, row in enumerate(rows):
        if len(row) != w:
            errors.append(f"fila {r}: ancho {len(row)} != {w}")
        for c, ch in enumerate(row):
            if ch not in KNOWN:
                errors.append(f"({c},{r}): simbolo desconocido {ch!r}")
    if errors:
        return errors
    for r in range(h):
        for c in range(w):
            if (r in (0, h - 1) or c in (0, w - 1)) and rows[r][c] not in SOLID:
                errors.append(f"borde abierto en ({c},{r})")
    for r in range(h):
        for c in range(w):
            a = rows[r][c]
            b = rows[h - 1 - r][w - 1 - c]
            if SWAP.get(a, a) != b:
                errors.append(f"asimetria en ({c},{r}): {a!r} vs {b!r}")
                break
    spawns = [(c, r) for r in range(h) for c in range(w) if rows[r][c] in "AB"]
    teams = {rows[r][c] for c, r in spawns}
    if teams != {"A", "B"}:
        errors.append("faltan spawns de algun equipo (A y B)")

    def fits(c, r):
        # un combatiente (radio 20) necesita un hueco de 2x2 tiles de 32
        return all(0 <= c + dc < w and 0 <= r + dr < h and rows[r + dr][c + dc] in WALKABLE
                   for dc in (0, 1) for dr in (0, 1))

    def anchor(c, r):
        for dc, dr in ((0, 0), (-1, 0), (0, -1), (-1, -1)):
            if fits(c + dc, r + dr):
                return (c + dc, r + dr)
        return None

    anchors = []
    for c, r in spawns:
        a = anchor(c, r)
        if a is None:
            errors.append(f"spawn ({c},{r}) sin espacio libre de 2x2")
        else:
            anchors.append(a)
    if anchors:
        seen = {anchors[0]}
        q = deque([anchors[0]])
        while q:
            c, r = q.popleft()
            for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (c + dc, r + dr)
                if n not in seen and fits(*n):
                    seen.add(n)
                    q.append(n)
        for a in anchors:
            if a not in seen:
                errors.append(f"spawn cerca de {a} inalcanzable desde el primero")
        free = sum(1 for r in range(h) for c in range(w) if rows[r][c] in WALKABLE)
        reach = {(c + dc, r + dr) for c, r in seen for dc in (0, 1) for dr in (0, 1)}
        lost = free - len(reach)
        if lost > free * 0.05:
            errors.append(f"{lost} casillas libres no las alcanza un cuerpo (huecos de 1 tile?)")
    return errors


def main():
    files = sorted((ROOT / "data" / "arenas").glob("*.tres"))
    if not files:
        print("no hay mapas en data/arenas")
        return 1
    failed = False
    for f in files:
        errs = check(load_rows(f))
        print(("OK   " if not errs else "FALLA") + f"  {f.name}")
        for e in errs[:20]:
            print("     -", e)
        failed |= bool(errs)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
