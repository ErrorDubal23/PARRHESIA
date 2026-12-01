"""Genera, leyendo la base viva, los archivos de la entrega que no se escriben a mano.

    uv run python scripts/entrega/generar_entrega.py

- docs/entrega/diccionario_datos.md   cada tabla y columna con tipo, nulos, llaves y descripción (COMMENT ON)
- docs/entrega/anexo_logica.md         cada función, procedimiento, vista y trigger con su propósito
- sql/01_schema.sql … 05_triggers.sql  el esquema exportado por tipo de objeto (estructura sugerida del enunciado)
- sql/07_permisos.sql                  los GRANT de cada rol de servicio

Las descripciones salen de la propia base (migraciones 0040 y 0041), así que nunca quedan desactualizadas.
La fuente de verdad sigue siendo db/migrations/: los archivos de sql/ son para leer, no para crear la base.
sql/06_seed.sql no se genera: está escrito a mano y sí se puede ejecutar.
"""

from __future__ import annotations

import re
import subprocess
import sys
from collections import defaultdict
from datetime import date
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "src"))

from app.db import connect  # noqa: E402

ESQUEMAS = ["oficial", "social", "verificacion", "ia", "temas", "util"]
EN = "(" + ", ".join(f"'{e}'" for e in ESQUEMAS) + ")"
SIN_EXTENSION = ("NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid = 'pg_proc'::regclass "
                 "AND d.objid = p.oid AND d.deptype = 'e')")
AVISO = "Generado por `scripts/entrega/generar_entrega.py` desde la base; no se edita a mano."


def md(texto: str | None) -> str:
    return (texto or "").replace("|", "\\|").replace("\n", " ")


def diccionario(conn) -> str:
    tablas = conn.execute(f"""
        SELECT n.nspname, c.relname, obj_description(c.oid, 'pg_class'), c.oid
        FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE c.relkind IN ('r', 'p') AND n.nspname IN {EN}
        ORDER BY array_position(ARRAY{ESQUEMAS}::text[], n.nspname::text), c.relname""").fetchall()
    llaves = defaultdict(list)
    for oid, col, texto in conn.execute(f"""
        SELECT k.conrelid, a.attname,
               CASE k.contype WHEN 'p' THEN 'PK' WHEN 'u' THEN 'UQ'
                    ELSE 'FK → ' || k.confrelid::regclass::text END
        FROM pg_constraint k JOIN unnest(k.conkey) AS u(attnum) ON true
        JOIN pg_attribute a ON a.attrelid = k.conrelid AND a.attnum = u.attnum
        WHERE k.contype IN ('p', 'u', 'f') AND k.connamespace::regnamespace::text IN {EN}"""):
        llaves[(oid, col)].append(texto)
    total_col = 0
    partes = [f"# Diccionario de datos\n\n{AVISO}\n"]
    esquema_actual = None
    for esquema, tabla, comentario, oid in tablas:
        if esquema != esquema_actual:
            partes.append(f"\n## Esquema `{esquema}`\n")
            esquema_actual = esquema
        partes.append(f"\n### `{esquema}.{tabla}`\n\n{md(comentario)}\n\n"
                      "| Columna | Tipo | Nulo | Llave | Descripción |\n|---|---|---|---|---|")
        for col, tipo, nulo, desc in conn.execute("""
            SELECT a.attname, format_type(a.atttypid, a.atttypmod), NOT a.attnotnull, col_description(a.attrelid, a.attnum)
            FROM pg_attribute a WHERE a.attrelid = %s AND a.attnum > 0 AND NOT a.attisdropped ORDER BY a.attnum""", (oid,)):
            total_col += 1
            partes.append(f"| `{col}` | {tipo} | {'sí' if nulo else 'no'} | {', '.join(sorted(set(llaves[(oid, col)])))} | {md(desc)} |")
    partes.insert(1, f"\n{len(tablas)} tablas y {total_col} columnas en {len(ESQUEMAS) - 1} esquemas.\n")
    return "\n".join(partes) + "\n"


def anexo(conn) -> str:
    def rutinas(condicion: str):
        return conn.execute(f"""
            SELECT p.oid::regproc::text, pg_get_function_identity_arguments(p.oid),
                   pg_get_function_result(p.oid), obj_description(p.oid, 'pg_proc'), p.prosecdef
            FROM pg_proc p WHERE p.pronamespace::regnamespace::text IN {EN} AND {SIN_EXTENSION} AND {condicion}
            ORDER BY 1, 2""").fetchall()

    funciones = rutinas("p.prokind = 'f' AND p.prorettype <> 'trigger'::regtype")
    procedimientos = rutinas("p.prokind = 'p'")
    de_trigger = rutinas("p.prorettype = 'trigger'::regtype")
    vistas = conn.execute(f"""
        SELECT n.nspname || '.' || c.relname, CASE c.relkind WHEN 'm' THEN 'materializada' ELSE 'vista' END,
               obj_description(c.oid, 'pg_class'),
               (SELECT string_agg(DISTINCT t.relnamespace::regnamespace || '.' || t.relname, ', ')
                FROM pg_rewrite r JOIN pg_depend d ON d.objid = r.oid AND d.classid = 'pg_rewrite'::regclass
                JOIN pg_class t ON t.oid = d.refobjid AND t.relkind IN ('r', 'v', 'm')
                WHERE r.ev_class = c.oid AND t.oid <> c.oid)
        FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE c.relkind IN ('v', 'm') AND n.nspname IN {EN} ORDER BY 1""").fetchall()
    triggers = conn.execute(f"""
        SELECT c.relnamespace::regnamespace || '.' || c.relname, t.tgname,
               CASE WHEN t.tgtype & 2 = 2 THEN 'BEFORE' ELSE 'AFTER' END
               || CASE WHEN t.tgdeferrable THEN ' (diferido)' ELSE '' END,
               concat_ws(', ', CASE WHEN t.tgtype & 4 = 4 THEN 'INSERT' END, CASE WHEN t.tgtype & 16 = 16 THEN 'UPDATE' END,
                         CASE WHEN t.tgtype & 8 = 8 THEN 'DELETE' END)
               || CASE WHEN t.tgtype & 1 = 1 THEN ' · fila' ELSE ' · sentencia' END,
               t.tgfoid::regproc::text, obj_description(t.oid, 'pg_trigger')
        FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
        WHERE NOT t.tgisinternal AND c.relnamespace::regnamespace::text IN {EN} ORDER BY 1, 2""").fetchall()

    def tabla_rutinas(filas, con_resultado: bool) -> list[str]:
        cab = "| Nombre | Parámetros | Devuelve | Propósito |\n|---|---|---|---|" if con_resultado else \
              "| Nombre | Parámetros | Propósito |\n|---|---|---|"
        salida = [cab]
        for nombre, args, res, desc, definer in filas:
            extra = " *(SECURITY DEFINER)*" if definer else ""
            celdas = [f"`{nombre}`", f"`{md(args)}`" if args else "—"]
            if con_resultado:
                celdas.append(f"`{md(res)}`")
            celdas.append(md(desc) + extra)
            salida.append("| " + " | ".join(celdas) + " |")
        return salida

    partes = [
        "# Anexo · Lógica programable de la base", "", AVISO, "",
        "| Objeto | Cantidad |", "|---|---|",
        f"| Funciones | {len(funciones)} |", f"| Procedimientos almacenados | {len(procedimientos)} |",
        f"| Vistas (una materializada) | {len(vistas)} |", f"| Triggers | {len(triggers)} |",
        f"| Funciones de trigger | {len(de_trigger)} |", "",
        "Las funciones de la extensión `pg_trgm` (búsqueda por parecido) no se cuentan: no son nuestras.", "",
        "## Vistas", "", "| Vista | Tipo | Lee de | Propósito |", "|---|---|---|---|",
        *[f"| `{v}` | {t} | {md(lee)} | {md(d)} |" for v, t, d, lee in vistas], "",
        "## Procedimientos almacenados", "",
        "Todos corren en la transacción de quien los llama: si una validación falla, no queda nada a medias.", "",
        *tabla_rutinas(procedimientos, False), "",
        "## Funciones", "", *tabla_rutinas(funciones, True), "",
        "## Triggers", "", "| Tabla | Trigger | Momento | Eventos | Función | Propósito |", "|---|---|---|---|---|---|",
        *[f"| `{tb}` | `{n}` | {m} | {e} | `{f}` | {md(d)} |" for tb, n, m, e, f, d in triggers], "",
        "## Funciones de trigger", "", *tabla_rutinas(de_trigger, False), "",
    ]
    return "\n".join(partes)


# --- sql/ por tipo de objeto, a partir de pg_dump --schema-only -------------------------------------------
CABECERA = re.compile(r"^-- Name: (?P<nombre>.*?); Type: (?P<tipo>.*?); Schema: (?P<esquema>.*?);", re.M)
ARCHIVOS = {
    "01_schema.sql": "Esquemas, extensiones, tablas, secuencias, restricciones, índices y comentarios de tablas y columnas",
    "02_functions.sql": "Funciones (las de trigger están en 05_triggers.sql)",
    "03_procedures.sql": "Procedimientos almacenados",
    "04_views.sql": "Vistas y la vista materializada",
    "05_triggers.sql": "Funciones de trigger y triggers",
    "07_permisos.sql": "Permisos (GRANT/REVOKE) de cada rol de servicio",
}


def exportar_sql() -> dict[str, list[str]]:
    volcado = subprocess.run(
        ["docker", "compose", "exec", "-T", "db", "sh", "-c",
         'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --schema-only --no-owner '
         + " ".join(f"-n {e}" for e in ESQUEMAS)],
        cwd=RAIZ, check=True, capture_output=True, text=True).stdout
    marcas = list(CABECERA.finditer(volcado))
    bloques = []
    for i, m in enumerate(marcas):
        inicio = volcado.rfind("--\n", 0, m.start())
        fin = volcado.rfind("--\n", 0, marcas[i + 1].start()) if i + 1 < len(marcas) else len(volcado)
        bloques.append((m["tipo"], m["nombre"], m["esquema"], volcado[inicio:fin].strip() + "\n"))
    # De qué archivo es cada función: las que devuelven trigger van con los triggers.
    de_rutina = {}
    vistas = set()
    for tipo, nombre, esquema, texto in bloques:
        if tipo == "FUNCTION":
            de_rutina[(esquema, nombre)] = "05_triggers.sql" if "RETURNS trigger" in texto else "02_functions.sql"
        elif tipo == "PROCEDURE":
            de_rutina[(esquema, nombre)] = "03_procedures.sql"
        elif tipo in ("VIEW", "MATERIALIZED VIEW"):
            vistas.add((esquema, nombre))
    salida: dict[str, list[str]] = defaultdict(list)
    for tipo, nombre, esquema, texto in bloques:
        if tipo in ("FUNCTION", "PROCEDURE"):
            destino = de_rutina[(esquema, nombre)]
        elif tipo in ("VIEW", "MATERIALIZED VIEW", "MATERIALIZED VIEW DATA"):
            destino = "04_views.sql"
        elif tipo == "INDEX" and any(f"ON {e}.{v} " in texto for e, v in vistas):
            destino = "04_views.sql"
        elif tipo == "TRIGGER":
            destino = "05_triggers.sql"
        elif tipo == "ACL":
            destino = "07_permisos.sql"
        elif tipo == "COMMENT":
            objeto = nombre.split(" ", 1)
            clase = objeto[0]
            if clase in ("FUNCTION", "PROCEDURE"):
                destino = de_rutina.get((esquema, objeto[1]), "02_functions.sql")
            elif clase == "TRIGGER":
                destino = "05_triggers.sql"
            elif nombre.startswith(("VIEW", "MATERIALIZED VIEW")):
                destino = "04_views.sql"
            else:
                destino = "01_schema.sql"
        else:
            destino = "01_schema.sql"
        salida[destino].append(texto)
    return salida


def main() -> int:
    entrega = RAIZ / "docs" / "entrega"
    entrega.mkdir(parents=True, exist_ok=True)
    with connect() as conn:
        (entrega / "diccionario_datos.md").write_text(diccionario(conn), encoding="utf-8")
        (entrega / "anexo_logica.md").write_text(anexo(conn), encoding="utf-8")
    carpeta = RAIZ / "sql"
    carpeta.mkdir(exist_ok=True)
    for archivo, bloques in sorted(exportar_sql().items()):
        cab = (f"-- {archivo} · {ARCHIVOS[archivo]}\n"
               f"-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py ({date.today().isoformat()}).\n"
               "-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'\n"
               "-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.\n\n")
        (carpeta / archivo).write_text(cab + "\n".join(bloques), encoding="utf-8")
        print(f"sql/{archivo}: {len(bloques)} objetos")
    print("docs/entrega/diccionario_datos.md y docs/entrega/anexo_logica.md listos")
    return 0


if __name__ == "__main__":
    sys.exit(main())
