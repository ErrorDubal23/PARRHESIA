"""sql/06_seed.sql: la semilla en SQL puro carga por los procedimientos y se puede correr dos veces."""

from __future__ import annotations

from pathlib import Path

import psycopg

SEMILLA = (Path(__file__).resolve().parents[1] / "sql" / "06_seed.sql").read_text(encoding="utf-8")


def test_sql_seed_loads_through_procedures_and_is_idempotent(test_db_url):
    with psycopg.connect(test_db_url, autocommit=True) as c:
        c.execute("TRUNCATE social.cambio_rol, social.usuario, social.publicacion, social.etiqueta,"
                  " social.evento_salida, social.comunidad CASCADE")
        for _ in range(2):                                   # la segunda vez no hace nada
            c.execute(SEMILLA)
        perfiles = c.execute("SELECT nombre_usuario, seguidores, seguidos, publicaciones FROM social.perfil_publico"
                             " WHERE nombre_usuario LIKE 'semilla%' ORDER BY 1").fetchall()
        assert perfiles == [("semilla_ana", 2, 1, 1), ("semilla_beto", 1, 1, 2), ("semilla_carla", 0, 1, 2)]
        assert c.execute("SELECT total_integrantes, total_publicaciones FROM social.actividad_comunidad"
                         " WHERE nombre = 'Semilla de datos abiertos'").fetchone() == (2, 1)
        # Pasó por los triggers: contadores al día y eventos en el outbox para Neo4j.
        assert c.execute("SELECT total_respuestas, total_reacciones FROM social.publicacion p JOIN social.usuario u"
                         " ON u.id = p.autor_id WHERE u.nombre_usuario = 'semilla_ana'"
                         " AND p.comunidad_id IS NULL").fetchone() == (1, 2)
        assert c.execute("SELECT count(*) FROM social.evento_salida").fetchone()[0] > 10
        c.execute("TRUNCATE social.cambio_rol, social.usuario, social.publicacion, social.etiqueta,"
                  " social.evento_salida, social.comunidad CASCADE")
