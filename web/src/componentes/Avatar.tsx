// Foto de perfil o, si no hay, la inicial. La foto la sirve el propio servicio (CSP: solo 'self').
// Sin foto, la inicial va sobre uno de los diez fondos de los avatares ilustrados (los mismos de la demo), elegido
// por el nombre: cada persona conserva siempre su color y el color no dice nada de ella.
// Diez fondos apagados (los mismos de db/semillas/generar_avatares.py); en los claros la letra va oscura.
const FONDOS = [
  { fondo: "#f2c24f", letra: "#3a2a08" }, { fondo: "#5a8fc1", letra: "#ffffff" }, { fondo: "#7aab6e", letra: "#ffffff" },
  { fondo: "#4ea6a4", letra: "#ffffff" }, { fondo: "#7d9bb3", letra: "#ffffff" }, { fondo: "#e07a5f", letra: "#ffffff" },
  { fondo: "#b58bd6", letra: "#ffffff" }, { fondo: "#e8a0a8", letra: "#3d1f24" }, { fondo: "#8cc7e8", letra: "#102a3a" },
  { fondo: "#c9a56b", letra: "#2e2210" },
];

export function colorDeInicial(nombre: string) {
  let h = 2166136261;                                   // FNV-1a: reparte bien aunque los nombres se parezcan
  for (const ch of nombre) h = Math.imul(h ^ ch.charCodeAt(0), 16777619) >>> 0;
  // Mezcla final (como en los generadores de números): sin ella, ids parecidos caían casi todos en el mismo color.
  h = Math.imul((h ^ (h >>> 16)) >>> 0, 0x45d9f3b) >>> 0;
  h = Math.imul((h ^ (h >>> 16)) >>> 0, 0x45d9f3b) >>> 0;
  return FONDOS[((h ^ (h >>> 16)) >>> 0) % FONDOS.length];
}

export function Avatar({ nombre, foto, grande = false }: { nombre: string; foto?: string | null; grande?: boolean }) {
  const clase = `avatar${grande ? " avatar--grande" : ""}`;
  if (foto) return <img className={`${clase} avatar--foto`} src={foto} alt="" loading="lazy" decoding="async" />;
  const { fondo, letra } = colorDeInicial(nombre);
  return <span className={clase} style={{ background: fondo, color: letra }} aria-hidden="true">{nombre.slice(0, 1).toUpperCase()}</span>;
}
