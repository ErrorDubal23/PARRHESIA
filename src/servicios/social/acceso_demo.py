"""Acceso rápido a las cuentas de la demo, para la presentación (como en WheelsOn).

Solo existe si ACCESO_RAPIDO_DEMO=1 en .env; apagado (lo normal), las dos rutas responden 404 como cualquier ruta
que no existe. Aun encendido tiene tres candados: solo las cuentas de esta lista, solo si su correo es de la demo
(@demo.parrhesia.local) y solo si están activas. Nunca sirve para una cuenta real, ni la del administrador del
proyecto. La sesión se crea con el mismo procedimiento que el inicio de sesión normal (social.iniciar_sesion) y
viaja en la misma cookie HttpOnly. Como cualquier escritura, exige el encabezado X-Parrhesia y el mismo origen.
"""

from __future__ import annotations

from fastapi import APIRouter, Depends, Request, Response

from servicios.comun.configuracion import variable
from servicios.comun.errores import ErrorApi
from servicios.comun.sesion import DURACION, ENCABEZADO_CSRF, _mismo_origen, emitir, poner_cookie

router = APIRouter()
DOMINIO = "@demo.parrhesia.local"

# Las cuentas de la presentación y qué muestra cada una. Los roles los pone db/semillas/demo.py, con bitácora.
CUENTAS = {
    "laura_castano": "Usuaria: modera dos comunidades y tiene el inicio lleno",
    "camila_ortega": "Administra la comunidad Datos abiertos Colombia",
    "mariana_quintero": "Verificadora: revisa las verificaciones",
    "valentina_rios": "Administradora de Parrhesia: equipo y roles",
}


def encendido() -> bool:
    return (variable("ACCESO_RAPIDO_DEMO", "0") or "0").strip() == "1"


def _exigir_encendido() -> None:
    if not encendido():
        raise ErrorApi("no_encontrado", 404, "No existe esa ruta.")


def _conexion(request: Request):
    with request.app.state.pool.connection() as conn:
        yield conn


@router.get("/v1/acceso-rapido")
def cuentas(conn=Depends(_conexion)):
    _exigir_encendido()
    from servicios.social import fotos  # aquí para no crear un ciclo al importar
    filas = conn.execute(
        "SELECT nombre_usuario, nombre_visible, rol, foto FROM social.usuario"
        " WHERE nombre_usuario = ANY(%s) AND correo LIKE %s AND estado = 'activo'",
        (list(CUENTAS), f"%{DOMINIO}")).fetchall()
    orden = list(CUENTAS)
    return {"cuentas": sorted(({"nombre_usuario": f[0], "nombre_visible": f[1], "rol": f[2], "foto": fotos.url(f[3]),
                                "descripcion": CUENTAS[f[0]]} for f in filas), key=lambda c: orden.index(c["nombre_usuario"]))}


@router.post("/v1/acceso-rapido/{nombre_usuario}")
def entrar(nombre_usuario: str, request: Request, respuesta: Response, conn=Depends(_conexion)):
    _exigir_encendido()
    if request.headers.get(ENCABEZADO_CSRF) != "1" or not _mismo_origen(request):
        raise ErrorApi("origen_no_permitido", 403, "La petición no viene de la aplicación.")
    if nombre_usuario not in CUENTAS:
        raise ErrorApi("no_encontrado", 404, "No existe esa cuenta de demostración.")
    fila = conn.execute("SELECT id, nombre_usuario FROM social.usuario WHERE nombre_usuario = %s AND correo LIKE %s"
                        " AND estado = 'activo'", (nombre_usuario, f"%{DOMINIO}")).fetchone()
    if fila is None:
        raise ErrorApi("no_encontrado", 404, "No existe esa cuenta de demostración.")
    jti, vence = conn.execute("CALL social.iniciar_sesion(%s, %s, %s, NULL, NULL)",
                              (fila[0], request.headers.get("user-agent"), DURACION)).fetchone()
    poner_cookie(respuesta, emitir(str(jti), str(fila[0]), vence), vence)
    from servicios.social.api import perfil
    return {"vence_en": vence.isoformat(), "usuario": perfil(fila[1], conn)}
