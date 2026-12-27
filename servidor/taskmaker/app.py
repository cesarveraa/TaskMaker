"""La API de TaskMaker: cuentas, perfil y tareas."""

import hashlib
import hmac
import io
import json
import os
import secrets
import time
import warnings
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Annotated, Literal

from fastapi import Depends, FastAPI, HTTPException, Request, Response
from fastapi.concurrency import run_in_threadpool
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from PIL import Image, ImageOps, UnidentifiedImageError
from pydantic import AfterValidator, BaseModel, StringConstraints, model_validator

from .base import Base

RAIZ = Path(__file__).resolve().parents[2]
DIAS_SESION = 60
MAX_TAREAS = 2000
MAX_BYTES, MAX_PIXELES = 6 * 1024 * 1024, 40_000_000
LADO = {"foto": 400, "portada": 1200}
INTENTOS, VENTANA = 8, 600
REGISTROS = 20


def _texto(minimo: int, maximo: int):
    return Annotated[str, StringConstraints(strip_whitespace=True, min_length=minimo, max_length=maximo)]


def _sin_zona(v: datetime) -> datetime:
    if v.tzinfo:
        raise ValueError("va sin zona horaria")
    return v.replace(second=0, microsecond=0)


Correo = Annotated[str, StringConstraints(strip_whitespace=True, to_lower=True, max_length=120, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")]
Clave = Annotated[str, StringConstraints(max_length=200)]
Hora = Annotated[datetime, AfterValidator(_sin_zona)]
Identidad = Annotated[str, StringConstraints(pattern=r"^[a-z0-9-]{1,40}$")]
Cual = Literal["foto", "portada"]


class Registro(BaseModel):
    nombre: _texto(1, 80)
    correo: Correo
    clave: Clave


class Entrada(BaseModel):
    correo: Correo
    clave: Clave


class SoloClave(BaseModel):
    clave: Clave


class Perfil(BaseModel):
    nombre: _texto(1, 80)
    bio: _texto(0, 300) = ""


class Tarea(BaseModel):
    """Las horas son las del reloj de la persona, sin zona."""

    titulo: _texto(1, 120)
    nota: _texto(0, 1000) = ""
    categoria: Literal["estudio", "salud", "casa", "otras", "personal", "compras", "social", "viajes", "trabajo"]
    estado: Literal["pendiente", "progreso", "completada"]
    inicio: Hora
    fin: Hora

    @model_validator(mode="after")
    def _orden(self):
        if self.fin < self.inicio:
            raise ValueError("el fin va después del inicio")
        return self


def cifrar(clave: str, sal: bytes | None = None) -> str:
    sal = sal or secrets.token_bytes(16)
    return f"{sal.hex()}:{hashlib.scrypt(clave.encode(), salt=sal, n=2**14, r=8, p=1).hex()}"


def coincide(clave: str, guardada: str) -> bool:
    return hmac.compare_digest(cifrar(clave, bytes.fromhex(guardada.split(":")[0])), guardada)


NADIE = cifrar(secrets.token_hex(8))


def huella(llave: str) -> str:
    return hashlib.sha256(llave.encode()).hexdigest()


def falta_en_clave(clave: str) -> str | None:
    """Las mismas reglas que la app, en lib/servicio.dart."""
    if len(clave) < 8:
        return "La contraseña necesita al menos 8 caracteres."
    if not any(c.isupper() for c in clave):
        return "La contraseña necesita una letra mayúscula."
    if not any(c.islower() for c in clave):
        return "La contraseña necesita una letra minúscula."
    if not any(c.isdigit() for c in clave):
        return "La contraseña necesita un número."
    return None


def achicar(datos: bytes, lado: int) -> bytes:
    """Vuelve a guardar la foto como JPEG. De paso se pierde la ubicación que ponen los teléfonos."""
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("error", Image.DecompressionBombWarning)
            foto = Image.open(io.BytesIO(datos), formats=("JPEG", "PNG", "WEBP"))
            if foto.width * foto.height > MAX_PIXELES:
                raise HTTPException(413, "La foto es demasiado grande.")
            foto = ImageOps.exif_transpose(foto).convert("RGB")
            foto.thumbnail((lado, lado))
    except (UnidentifiedImageError, OSError, SyntaxError, ValueError, Image.DecompressionBombWarning):
        raise HTTPException(422, "No se pudo leer la foto. Usa una imagen JPG, PNG o WebP.") from None
    salida = io.BytesIO()
    foto.save(salida, "JPEG", quality=82, optimize=True)
    return salida.getvalue()


def sembrar(base: Base) -> None:
    """La cuenta de ejemplo, con las tareas de datos/ejemplos.json alrededor de hoy."""
    if base.uno("SELECT 1 FROM cuentas LIMIT 1"):
        return
    datos = json.loads((RAIZ / "datos" / "ejemplos.json").read_text())
    hoy = datetime.now(timezone(timedelta(hours=-4))).replace(hour=0, minute=0, second=0, microsecond=0, tzinfo=None)
    with base.juntos():
        p = datos["persona"]
        base.hacer("INSERT INTO cuentas VALUES (1, 'ana@example.com', ?, ?, ?)", p["nombre"], p["bio"], cifrar("Tareas2025"))
        for i, t in enumerate(datos["tareas"]):
            inicio = hoy + timedelta(days=t["dia"], minutes=t["minuto"])
            fin = inicio + timedelta(minutes=t["dura"])
            base.hacer(
                "INSERT INTO tareas VALUES (1, ?, ?, ?, ?, ?, ?, ?)",
                f"ejemplo-{i}", t["titulo"], t["nota"], t["categoria"], t["estado"], inicio.isoformat(), fin.isoformat(),
            )  # fmt: skip


def crear_app(archivo: str | None = None, ejemplos: bool | None = None) -> FastAPI:
    base = Base(archivo or os.environ.get("BASE_DATOS", str(RAIZ / "guardado" / "taskmaker.db")))
    if ejemplos if ejemplos is not None else os.environ.get("EJEMPLOS") == "1":
        sembrar(base)
    app = FastAPI(title="TaskMaker", version="2.0.0")
    app.state.base = base
    # La sesión va en un encabezado y no en una cookie: una web ajena no puede usar la de nadie.
    app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"], max_age=3600)
    fallos: dict[str, list[float]] = defaultdict(list)

    @app.exception_handler(RequestValidationError)
    def mal(_: Request, e: RequestValidationError) -> JSONResponse:
        campo = next((str(x) for x in reversed(e.errors()[0]["loc"]) if isinstance(x, str) and x != "body"), "datos")
        return JSONResponse({"detail": f"Hay algo que no se puede guardar así: {campo}."}, 422)

    def tope(que: str, pedido: Request, maximo: int, sumar: bool) -> None:
        ahora, llave = time.time(), f"{que}:{pedido.client.host if pedido.client else '?'}"
        fallos[llave] = [t for t in fallos[llave] if t > ahora - VENTANA]
        if len(fallos[llave]) >= maximo:
            raise HTTPException(429, "Demasiados intentos. Prueba en unos minutos.")
        if sumar:
            fallos[llave].append(ahora)

    def persona(pedido: Request) -> dict:
        tipo, _, llave = pedido.headers.get("authorization", "").partition(" ")
        fila = tipo == "Bearer" and base.uno(
            "SELECT c.* FROM sesiones s JOIN cuentas c ON c.id = s.cuenta WHERE s.huella = ? AND s.vence > ?",
            huella(llave), int(time.time()),
        )  # fmt: skip
        if not fila:
            raise HTTPException(401, "Vuelve a iniciar sesión.")
        return fila

    Persona = Annotated[dict, Depends(persona)]

    def ver(cuenta: int) -> dict:
        c = base.uno("SELECT nombre, correo, bio FROM cuentas WHERE id = ?", cuenta)
        fotos = {f["cual"]: f["id"] for f in base.todos("SELECT id, cual FROM fotos WHERE cuenta = ?", cuenta)}
        return {**c, "foto": fotos.get("foto"), "portada": fotos.get("portada")}

    def abrir(cuenta: int) -> dict:
        llave, ahora = secrets.token_urlsafe(32), int(time.time())
        base.hacer("DELETE FROM sesiones WHERE vence < ?", ahora)
        base.hacer("INSERT INTO sesiones VALUES (?, ?, ?)", huella(llave), cuenta, ahora + DIAS_SESION * 86400)
        return {"sesion": llave, "cuenta": ver(cuenta)}

    def exigir(clave: str, guardada: str | None, pedido: Request, codigo: int, texto: str) -> None:
        tope("clave", pedido, INTENTOS, False)
        if not coincide(clave, guardada or NADIE) or not guardada:
            tope("clave", pedido, INTENTOS, True)
            raise HTTPException(codigo, texto)

    @app.post("/cuentas", status_code=201, tags=["Cuenta"])
    def registrarse(d: Registro, pedido: Request) -> dict:
        tope("registro", pedido, REGISTROS, True)
        if falta := falta_en_clave(d.clave):
            raise HTTPException(422, falta)
        cifrada = cifrar(d.clave)
        with base.juntos():
            if base.uno("SELECT 1 FROM cuentas WHERE correo = ?", d.correo):
                raise HTTPException(409, "Ese correo ya tiene una cuenta. Inicia sesión.")
            base.hacer("INSERT INTO cuentas (correo, nombre, clave) VALUES (?, ?, ?)", d.correo, d.nombre, cifrada)
            nueva = base.uno("SELECT id FROM cuentas WHERE correo = ?", d.correo)["id"]
        return abrir(nueva)

    @app.post("/sesiones", status_code=201, tags=["Cuenta"])
    def entrar(d: Entrada, pedido: Request) -> dict:
        c = base.uno("SELECT id, clave FROM cuentas WHERE correo = ?", d.correo)
        exigir(d.clave, c and c["clave"], pedido, 403, "El correo o la contraseña no coinciden.")
        return abrir(c["id"])

    @app.delete("/sesiones", status_code=204, tags=["Cuenta"])
    def salir(pedido: Request) -> None:
        base.hacer("DELETE FROM sesiones WHERE huella = ?", huella(pedido.headers.get("authorization", "").partition(" ")[2]))

    @app.get("/cuenta", tags=["Cuenta"])
    def mi_cuenta(yo: Persona) -> dict:
        return ver(yo["id"])

    @app.put("/cuenta", tags=["Cuenta"])
    def cambiar(d: Perfil, yo: Persona) -> dict:
        base.hacer("UPDATE cuentas SET nombre = ?, bio = ? WHERE id = ?", d.nombre, d.bio, yo["id"])
        return ver(yo["id"])

    @app.post("/cuenta/borrar", status_code=204, tags=["Cuenta"])
    def borrar_cuenta(d: SoloClave, yo: Persona, pedido: Request) -> None:
        exigir(d.clave, yo["clave"], pedido, 403, "Esa no es tu contraseña.")
        base.hacer("DELETE FROM cuentas WHERE id = ?", yo["id"])

    @app.put(
        "/cuenta/{cual}",
        tags=["Cuenta"],
        openapi_extra={"requestBody": {"content": {"image/*": {"schema": {"type": "string", "format": "binary"}}}}},
    )
    async def poner_foto(cual: Cual, pedido: Request, yo: Persona) -> dict:
        """La imagen va tal cual en el cuerpo del pedido. Reemplaza a la anterior."""
        datos = bytearray()
        async for parte in pedido.stream():
            datos += parte
            if len(datos) > MAX_BYTES:
                raise HTTPException(413, "La foto pesa demasiado. El máximo es 6 MB.")

        def guardar() -> dict:
            jpeg = achicar(bytes(datos), LADO[cual])
            base.hacer("INSERT OR REPLACE INTO fotos (id, cuenta, cual, jpeg) VALUES (?, ?, ?, ?)", secrets.token_hex(16), yo["id"], cual, jpeg)
            return ver(yo["id"])

        return await run_in_threadpool(guardar)

    @app.delete("/cuenta/{cual}", tags=["Cuenta"])
    def quitar_foto(cual: Cual, yo: Persona) -> dict:
        base.hacer("DELETE FROM fotos WHERE cuenta = ? AND cual = ?", yo["id"], cual)
        return ver(yo["id"])

    @app.get("/fotos/{foto}", response_class=Response, tags=["Cuenta"])
    def ver_foto(foto: str) -> Response:
        f = base.uno("SELECT jpeg FROM fotos WHERE id = ?", foto)
        if not f:
            raise HTTPException(404, "Esa foto ya no está.")
        return Response(f["jpeg"], media_type="image/jpeg", headers={"Cache-Control": "private, max-age=31536000, immutable"})

    @app.get("/tareas", tags=["Tareas"])
    def tareas(yo: Persona) -> list[dict]:
        return base.todos("SELECT id, titulo, nota, categoria, estado, inicio, fin FROM tareas WHERE cuenta = ? ORDER BY fin, id", yo["id"])

    @app.put("/tareas/{tarea}", status_code=204, tags=["Tareas"])
    def guardar_tarea(tarea: Identidad, d: Tarea, yo: Persona) -> None:
        """Crea o cambia. El teléfono elige el identificador: repetir el pedido no duplica la tarea."""
        with base.juntos():
            esta = base.uno("SELECT 1 FROM tareas WHERE cuenta = ? AND id = ?", yo["id"], tarea)
            if not esta and base.uno("SELECT count(*) AS n FROM tareas WHERE cuenta = ?", yo["id"])["n"] >= MAX_TAREAS:
                raise HTTPException(409, f"Puedes tener hasta {MAX_TAREAS} tareas. Borra algunas completadas.")
            base.hacer(
                "INSERT OR REPLACE INTO tareas VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                yo["id"], tarea, d.titulo, d.nota, d.categoria, d.estado, d.inicio.isoformat(), d.fin.isoformat(),
            )  # fmt: skip

    @app.delete("/tareas/{tarea}", status_code=204, tags=["Tareas"])
    def borrar_tarea(tarea: Identidad, yo: Persona) -> None:
        base.hacer("DELETE FROM tareas WHERE cuenta = ? AND id = ?", yo["id"], tarea)

    @app.get("/salud", tags=["Servidor"])
    def salud() -> dict:
        base.uno("SELECT 1")
        return {"bien": True}

    return app
