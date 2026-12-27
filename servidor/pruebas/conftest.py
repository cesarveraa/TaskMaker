import pytest
from fastapi.testclient import TestClient

from taskmaker.app import crear_app

CLAVE = "Tareas2025"


@pytest.fixture
def app():
    return crear_app(":memory:", ejemplos=False)


@pytest.fixture
def cliente(app):
    return TestClient(app)


@pytest.fixture
def persona(app):
    """Registra a alguien y devuelve un cliente con su sesión."""

    def nueva(correo: str = "luis@example.com", nombre: str = "Luis") -> TestClient:
        c = TestClient(app)
        r = c.post("/cuentas", json={"nombre": nombre, "correo": correo, "clave": CLAVE})
        assert r.status_code == 201, r.text
        c.headers["Authorization"] = f"Bearer {r.json()['sesion']}"
        return c

    return nueva
