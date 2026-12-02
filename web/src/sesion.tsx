import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import { api, ErrorApi } from "./api";
import type { Usuario } from "./tipos";

interface Sesion {
  usuario: Usuario | null;
  cargando: boolean;
  /** El servidor o la base no responden: se muestra un aviso y no se deja entrar ni crear cuentas. */
  sinServicio: boolean;
  entrar: (correo: string, clave: string) => Promise<void>;
  salir: () => Promise<void>;
  refrescar: () => Promise<void>;
}

const Contexto = createContext<Sesion | null>(null);
// Avisa a las otras pestañas abiertas cuando se entra o se sale.
const canal = typeof BroadcastChannel !== "undefined" ? new BroadcastChannel("parrhesia-sesion") : null;

export function ProveedorSesion({ children }: { children: ReactNode }) {
  const [usuario, setUsuario] = useState<Usuario | null>(null);
  const [cargando, setCargando] = useState(true);
  const [sinServicio, setSinServicio] = useState(false);

  // Solo un 401 cierra la sesión. Si el servidor o la base fallan, la sesión se deja como estaba:
  // una caída no es lo mismo que haber salido.
  const consultar = useCallback(() => {
    api<Usuario>("/social/v1/yo")
      .then(setUsuario)
      .catch((e) => { if (e instanceof ErrorApi && e.estado === 401) setUsuario(null); })
      .finally(() => setCargando(false));
  }, []);

  useEffect(() => {
    consultar();
    const vencida = () => setUsuario(null);
    const mensaje = (e: MessageEvent) => (e.data === "salio" ? setUsuario(null) : consultar());
    const servicio = (e: Event) => {
      const caido = (e as CustomEvent<boolean>).detail;
      setSinServicio(caido);
      if (!caido) consultar(); // volvió: se relee la cuenta
    };
    window.addEventListener("sesion-vencida", vencida);
    window.addEventListener("servicio", servicio);
    canal?.addEventListener("message", mensaje);
    return () => {
      window.removeEventListener("sesion-vencida", vencida);
      window.removeEventListener("servicio", servicio);
      canal?.removeEventListener("message", mensaje);
    };
  }, [consultar]);

  // Mientras no haya servicio, se pregunta cada 4 segundos; la primera respuesta buena quita el aviso.
  useEffect(() => {
    if (!sinServicio) return;
    const id = window.setInterval(consultar, 4000);
    return () => window.clearInterval(id);
  }, [sinServicio, consultar]);

  const entrar = useCallback(async (correo: string, clave: string) => {
    const r = await api<{ usuario: Usuario }>("/social/v1/sesiones", { metodo: "POST", cuerpo: { correo, clave } });
    setUsuario(r.usuario);
    canal?.postMessage("entro");
  }, []);

  const salir = useCallback(async () => {
    try {
      await api("/social/v1/sesiones/actual", { metodo: "DELETE" }); // revoca la sesión en el servidor
    } finally {
      setUsuario(null);
      canal?.postMessage("salio");
    }
  }, []);

  // Después de editar el perfil: vuelve a leer la propia cuenta y avisa a las otras pestañas.
  const refrescar = useCallback(async () => {
    setUsuario(await api<Usuario>("/social/v1/yo"));
    canal?.postMessage("entro");
  }, []);

  return (
    <Contexto.Provider value={{ usuario, cargando, sinServicio, entrar, salir, refrescar }}>
      {sinServicio && (
        <p className="aviso aviso-servicio" role="status">
          El servidor no está disponible en este momento. Lo que ves puede estar incompleto; la página se recupera sola
          cuando vuelva.
        </p>
      )}
      {children}
    </Contexto.Provider>
  );
}

/** Lleva a entrar y, después, de vuelta a la página actual. */
export function useIrAEntrar() {
  const navegar = useNavigate();
  const { pathname, search } = useLocation();
  return () => navegar(`/entrar?siguiente=${encodeURIComponent(pathname + search)}`);
}

export function useSesion() {
  const s = useContext(Contexto);
  if (!s) throw new Error("useSesion fuera de ProveedorSesion");
  return s;
}
