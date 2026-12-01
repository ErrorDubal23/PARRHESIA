"""Acceso rápido a las cuentas de la demo (src/servicios/social/acceso_demo.py): apagado no existe; encendido solo
sirve para las cuentas de la lista con correo de la demo, y exige el encabezado X-Parrhesia y el mismo origen."""

from __future__ import annotations

import psycopg
import pytest
from fastapi.testclient import TestClient

HASH = "$argon2id$v=19$m=65536,t=3,p=4$KWq1JxzQhPsqVCYQrVhN9Q$h5Npch4awtabPe3D7qWusOCuwAfDce8ivJDeePyiRko"
CSRF = {"X-Parrhesia": "1"}


@pytest.fixture
def cliente(test_db_url, monkeypatch):
    monkeypatch.setenv("PG_URL_SOCIAL", test_db_url)
    monkeypatch.setenv("GRAFO_URL", "http://127.0.0.1:9")
    monkeypatch.setenv("COOKIE_SEGURA", "false")
    monkeypatch.setenv("ACCESO_RAPIDO_DEMO", "0")   # explícito: el .env de quien corre las pruebas puede tenerlo en 1
    from servicios.social.api import app
    with psycopg.connect(test_db_url, autocommit=True) as c:
        c.execute("TRUNCATE social.cambio_rol, social.usuario, social.publicacion, social.evento_salida, social.sesion CASCADE")
        for nombre, correo in (("laura_castano", "laura_castano@demo.parrhesia.local"),
                               ("mariana_quintero", "mariana_quintero@demo.parrhesia.local"),
                               ("valentina_rios", "valentina_rios@correo.co"),        # en la lista, pero no es de la demo
                               ("ana_demo", "ana_demo@demo.parrhesia.local")):          # de la demo, pero no está en la lista
            c.execute("CALL social.registrar_usuario(%s, %s, %s, %s, NULL)", (nombre, nombre.title(), correo, HASH))
    with TestClient(app) as c:
        yield c


def test_turned_off_the_routes_do_not_exist(cliente):
    assert cliente.get("/v1/acceso-rapido").status_code == 404
    assert cliente.post("/v1/acceso-rapido/laura_castano", headers=CSRF).status_code == 404


def test_turned_on_only_listed_demo_accounts_can_enter(cliente, monkeypatch):
    monkeypatch.setenv("ACCESO_RAPIDO_DEMO", "1")
    lista = cliente.get("/v1/acceso-rapido").json()["cuentas"]
    assert [c["nombre_usuario"] for c in lista] == ["laura_castano", "mariana_quintero"]   # en el orden de la lista
    assert cliente.post("/v1/acceso-rapido/valentina_rios", headers=CSRF).status_code == 404   # correo real
    assert cliente.post("/v1/acceso-rapido/ana_demo", headers=CSRF).status_code == 404         # fuera de la lista
    assert cliente.post("/v1/acceso-rapido/dubal_aguilar", headers=CSRF).status_code == 404


def test_turned_on_it_requires_the_csrf_header_and_the_same_origin(cliente, monkeypatch):
    monkeypatch.setenv("ACCESO_RAPIDO_DEMO", "1")
    assert cliente.post("/v1/acceso-rapido/laura_castano").status_code == 403
    ajeno = {**CSRF, "Origin": "https://sitio-ajeno.example"}
    assert cliente.post("/v1/acceso-rapido/laura_castano", headers=ajeno).status_code == 403


def test_turned_on_it_opens_a_normal_session(cliente, monkeypatch, test_db_url):
    monkeypatch.setenv("ACCESO_RAPIDO_DEMO", "1")
    r = cliente.post("/v1/acceso-rapido/laura_castano", headers=CSRF)
    assert r.status_code == 200 and r.json()["usuario"]["nombre_usuario"] == "laura_castano"
    assert "parrhesia_sesion" in r.cookies
    assert cliente.get("/v1/yo").json()["nombre_usuario"] == "laura_castano"
    with psycopg.connect(test_db_url) as c:      # la sesión queda en la base, como cualquier otra
        assert c.execute("SELECT count(*) FROM social.sesion s JOIN social.usuario u ON u.id = s.usuario_id"
                         " WHERE u.nombre_usuario = 'laura_castano' AND s.revocada_en IS NULL").fetchone()[0] == 1
    assert cliente.delete("/v1/sesiones/actual", headers=CSRF).status_code == 204
    assert cliente.get("/v1/yo").status_code == 401
