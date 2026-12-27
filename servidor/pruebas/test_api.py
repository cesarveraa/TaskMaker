import io
import time

import pytest
from fastapi.testclient import TestClient
from PIL import Image

from taskmaker import app as modulo
from taskmaker.app import crear_app

CLAVE = "Tareas2025"
TAREA = {
    "titulo": "Informe",
    "nota": "",
    "categoria": "estudio",
    "estado": "pendiente",
    "inicio": "2026-03-02T10:00:00",
    "fin": "2026-03-02T11:30:00",
}


def foto(ancho=3000, alto=1500, formato="PNG") -> bytes:
    b = io.BytesIO()
    Image.new("RGB", (ancho, alto), "teal").save(b, formato)
    return b.getvalue()


def test_registro_sesion_y_salida(cliente):
    r = cliente.post("/cuentas", json={"nombre": " Luis ", "correo": " LUIS@example.com ", "clave": CLAVE})
    assert r.status_code == 201
    assert r.json()["cuenta"] == {"nombre": "Luis", "correo": "luis@example.com", "bio": "", "foto": None, "portada": None}
    assert cliente.get("/cuenta").status_code == 401
    e = cliente.post("/sesiones", json={"correo": "Luis@example.com", "clave": CLAVE})
    con = {"Authorization": f"Bearer {e.json()['sesion']}"}
    assert cliente.get("/cuenta", headers=con).json()["nombre"] == "Luis"
    assert cliente.delete("/sesiones", headers=con).status_code == 204
    assert cliente.get("/cuenta", headers=con).status_code == 401


def test_la_base_no_guarda_ni_la_clave_ni_la_sesion(app, persona):
    llave = persona().headers["Authorization"].split()[1]
    guardado = str(app.state.base.todos("SELECT * FROM cuentas") + app.state.base.todos("SELECT * FROM sesiones"))
    assert CLAVE not in guardado and llave not in guardado


@pytest.mark.parametrize(
    "clave,falta", [("Corta1", "8 caracteres"), ("sinmayuscula1", "mayúscula"), ("SINMINUSCULA1", "minúscula"), ("SinNumeros", "un número")]
)
def test_claves_debiles(cliente, clave, falta):
    r = cliente.post("/cuentas", json={"nombre": "Luis", "correo": "luis@example.com", "clave": clave})
    assert r.status_code == 422 and falta in r.json()["detail"]


def test_correo_repetido_o_mal_escrito(cliente, persona):
    persona()
    assert cliente.post("/cuentas", json={"nombre": "Otro", "correo": "LUIS@example.com", "clave": CLAVE}).status_code == 409
    r = cliente.post("/cuentas", json={"nombre": "Otro", "correo": "no-es-correo", "clave": CLAVE})
    assert r.status_code == 422 and r.json()["detail"] == "Hay algo que no se puede guardar así: correo."


def test_no_se_puede_adivinar_la_clave(cliente, persona):
    persona()
    mal = {"correo": "luis@example.com", "clave": "no-es"}
    assert cliente.post("/sesiones", json={**mal, "correo": "nadie@example.com"}).json() == cliente.post("/sesiones", json=mal).json()
    assert [cliente.post("/sesiones", json=mal).status_code for _ in range(7)] == [403] * 6 + [429]
    assert cliente.post("/sesiones", json={"correo": "luis@example.com", "clave": CLAVE}).status_code == 429


def test_la_sesion_vence(persona, monkeypatch):
    yo = persona()
    despues = time.time() + modulo.DIAS_SESION * 86400 + 5
    monkeypatch.setattr(modulo.time, "time", lambda: despues)
    assert yo.get("/cuenta").status_code == 401


def test_tareas(persona):
    yo = persona()
    assert yo.put("/tareas/a1", json=TAREA).status_code == 204
    assert yo.put("/tareas/a1", json=TAREA).status_code == 204
    assert yo.get("/tareas").json() == [{"id": "a1", **TAREA}]
    yo.put("/tareas/a1", json={**TAREA, "titulo": " Informe final ", "estado": "completada"})
    yo.put("/tareas/b2", json={**TAREA, "fin": "2026-03-02T10:30:00"})
    assert [(t["id"], t["titulo"], t["estado"]) for t in yo.get("/tareas").json()] == [
        ("b2", "Informe", "pendiente"),
        ("a1", "Informe final", "completada"),
    ]
    assert yo.delete("/tareas/a1").status_code == 204
    assert [t["id"] for t in yo.get("/tareas").json()] == ["b2"]


def test_cada_persona_ve_solo_lo_suyo(cliente, persona):
    luis, ana = persona(), persona("ana@example.com", "Ana")
    luis.put("/tareas/a1", json=TAREA)
    ana.put("/tareas/a1", json={**TAREA, "titulo": "De Ana"})
    ana.delete("/tareas/a1")
    assert ana.get("/tareas").json() == []
    assert [t["titulo"] for t in luis.get("/tareas").json()] == ["Informe"]
    assert cliente.get("/tareas").status_code == cliente.put("/tareas/a1", json=TAREA).status_code == cliente.delete("/tareas/a1").status_code == 401


@pytest.mark.parametrize(
    "cambio",
    [
        {"titulo": "  "},
        {"titulo": "x" * 121},
        {"categoria": "otra"},
        {"estado": "2"},
        {"fin": "2026-03-02T09:59:00"},
        {"inicio": "ayer"},
        {"inicio": "2026-03-02T10:00:00Z"},
    ],
)
def test_tareas_mal_hechas(persona, cambio):
    yo = persona()
    assert yo.put("/tareas/a1", json=TAREA | cambio).status_code == 422
    assert yo.get("/tareas").json() == []


def test_tope_de_tareas(persona, monkeypatch):
    monkeypatch.setattr(modulo, "MAX_TAREAS", 2)
    yo = persona()
    assert [yo.put(f"/tareas/{i}", json=TAREA).status_code for i in range(3)] == [204, 204, 409]
    assert yo.put("/tareas/1", json=TAREA).status_code == 204


def test_perfil_y_fotos(cliente, persona):
    yo = persona()
    assert yo.put("/cuenta", json={"nombre": "Luis M.", "bio": "Hola"}).json()["bio"] == "Hola"
    primera = yo.put("/cuenta/foto", content=foto()).json()["foto"]
    r = cliente.get(f"/fotos/{primera}")
    assert r.headers["content-type"] == "image/jpeg" and Image.open(io.BytesIO(r.content)).size == (400, 200)
    segunda = yo.put("/cuenta/foto", content=foto(100, 100)).json()["foto"]
    assert segunda != primera and cliente.get(f"/fotos/{primera}").status_code == 404
    assert yo.put("/cuenta/portada", content=foto()).json()["foto"] == segunda
    assert yo.delete("/cuenta/foto").json()["foto"] is None and yo.get("/cuenta").json()["portada"]


def test_fotos_que_no_sirven(persona, monkeypatch):
    yo = persona()
    assert yo.put("/cuenta/foto", content=b"<svg/>").status_code == 422
    assert yo.put("/cuenta/otra", content=foto(9, 9)).status_code == 422
    monkeypatch.setattr(modulo, "MAX_BYTES", 50)
    assert yo.put("/cuenta/foto", content=foto()).status_code == 413


def test_borrar_la_cuenta_se_lleva_todo(app, persona):
    yo = persona()
    yo.put("/tareas/a1", json=TAREA)
    yo.put("/cuenta/foto", content=foto(9, 9))
    assert yo.post("/cuenta/borrar", json={"clave": "no-es"}).status_code == 403
    assert yo.post("/cuenta/borrar", json={"clave": CLAVE}).status_code == 204
    assert [app.state.base.uno(f"SELECT count(*) AS n FROM {t}")["n"] for t in ("cuentas", "sesiones", "tareas", "fotos")] == [0] * 4


def test_ejemplos(tmp_path):
    for _ in range(2):
        c = TestClient(crear_app(str(tmp_path / "x.db"), ejemplos=True))
    r = c.post("/sesiones", json={"correo": "ana@example.com", "clave": CLAVE}).json()
    tareas = c.get("/tareas", headers={"Authorization": f"Bearer {r['sesion']}"}).json()
    assert len(tareas) == 12 and {t["estado"] for t in tareas} == {"pendiente", "progreso", "completada"}
    assert c.get("/salud").json() == {"bien": True}
