-- 02_functions.sql · Funciones (las de trigger están en 05_triggers.sql)
-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py (2026-11-30).
-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'
-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.

--
-- Name: PROCEDURE configurar_credencial(IN p_alias text, IN p_proveedor text, IN p_habilitada boolean); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON PROCEDURE ia.configurar_credencial(IN p_alias text, IN p_proveedor text, IN p_habilitada boolean) IS 'registra o habilita una cuenta del proveedor por alias (la llave secreta nunca entra a la base)';

--
-- Name: elegir_credencial(text); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.elegir_credencial(p_proveedor text) RETURNS text
    LANGUAGE sql STABLE
    AS $$
    SELECT c.alias
    FROM ia.credencial c
    LEFT JOIN LATERAL (SELECT max(i.iniciado_en) AS ultimo_uso FROM ia.intento i
                       WHERE i.credencial_alias = c.alias) u ON true
    WHERE c.proveedor = p_proveedor AND c.habilitada
      AND (c.pausada_hasta IS NULL OR c.pausada_hasta <= now())
    ORDER BY u.ultimo_uso NULLS FIRST, c.alias
    LIMIT 1;
$$;

--
-- Name: FUNCTION elegir_credencial(p_proveedor text); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.elegir_credencial(p_proveedor text) IS 'Cuenta disponible que lleva más tiempo sin usarse; nulo si todas están en pausa';

--
-- Name: PROCEDURE encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON PROCEDURE ia.encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean) IS 'Encola un trabajo, o devuelve el ya resuelto (caché), el ya fallido (definitivo) o el ya pendiente';

--
-- Name: estado_cola(); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.estado_cola() RETURNS TABLE(tipo text, estado text, total bigint)
    LANGUAGE sql STABLE
    AS $$
    SELECT tipo, estado, count(*) FROM ia.trabajo GROUP BY tipo, estado ORDER BY tipo, estado;
$$;

--
-- Name: FUNCTION estado_cola(); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.estado_cola() IS 'Resumen de la cola de IA: trabajos por tipo y estado';

--
-- Name: primer_proveedor_habilitado(text[]); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.primer_proveedor_habilitado(p_preferidos text[]) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT p.proveedor
    FROM unnest(p_preferidos) WITH ORDINALITY AS p(proveedor, orden)
    WHERE EXISTS (SELECT 1 FROM ia.credencial c WHERE c.proveedor = p.proveedor AND c.habilitada)
    ORDER BY p.orden
    LIMIT 1;
$$;

--
-- Name: FUNCTION primer_proveedor_habilitado(p_preferidos text[]); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.primer_proveedor_habilitado(p_preferidos text[]) IS 'Primer proveedor de la lista con alguna cuenta habilitada; nulo si ninguno';

--
-- Name: prioridad_trabajo(text); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.prioridad_trabajo(p_tipo text) RETURNS smallint
    LANGUAGE sql IMMUTABLE
    AS $$
    SELECT CASE p_tipo
        WHEN 'extraer_afirmaciones' THEN 0
        WHEN 'extraer_declaraciones' THEN 1
        WHEN 'agrupar_temas' THEN 1
        ELSE 2
    END::smallint;
$$;

--
-- Name: FUNCTION prioridad_trabajo(p_tipo text); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.prioridad_trabajo(p_tipo text) IS 'Orden de atención de la cola: 0 lo que una persona espera, 1 temas del día, 2 lo que acompaña a una conclusión';

--
-- Name: PROCEDURE registrar_intento(IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON PROCEDURE ia.registrar_intento(IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone) IS 'Guarda un intento y mueve el trabajo y la cuenta según el resultado';

--
-- Name: resultado_trabajo(uuid); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.resultado_trabajo(p_trabajo_id uuid) RETURNS TABLE(estado text, salida jsonb)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT estado, salida FROM ia.trabajo WHERE id = p_trabajo_id;
$$;

--
-- Name: FUNCTION resultado_trabajo(p_trabajo_id uuid); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.resultado_trabajo(p_trabajo_id uuid) IS 'Estado y salida de un trabajo, para quien lo encoló';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: tomar_trabajo(text[], text[]); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.tomar_trabajo(p_tipos text[], p_proveedores text[]) RETURNS SETOF ia.trabajo
    LANGUAGE sql
    AS $$
    UPDATE ia.trabajo t
    SET estado = 'en_curso',
        proximo_intento_en = now() + interval '5 minutes'
    WHERE t.id = (
        SELECT c.id FROM ia.trabajo c
        WHERE c.tipo = ANY (p_tipos)
          AND (c.proveedor IS NULL OR c.proveedor = ANY (p_proveedores))
          AND c.estado IN ('en_cola', 'en_curso')
          AND c.proximo_intento_en <= now()
        ORDER BY ia.prioridad_trabajo(c.tipo), c.proximo_intento_en
        FOR UPDATE SKIP LOCKED
        LIMIT 1)
    RETURNING t.*;
$$;

--
-- Name: FUNCTION tomar_trabajo(p_tipos text[], p_proveedores text[]); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.tomar_trabajo(p_tipos text[], p_proveedores text[]) IS 'Toma el trabajo listo de mayor prioridad de un proveedor disponible, sin chocar con otros trabajadores (SKIP LOCKED)';

--
-- Name: alertas_abiertas(text); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.alertas_abiertas(p_codigo_serie text) RETURNS TABLE(alerta_id uuid, periodo text, territorio text, tipo text, valor numeric, creado_en timestamp with time zone)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT a.id, a.periodo, a.territorio, a.tipo, a.valor, a.creado_en
    FROM oficial.alerta a JOIN oficial.serie s ON s.id = a.serie_id
    WHERE s.codigo = p_codigo_serie AND a.estado = 'abierta'
    ORDER BY a.periodo, a.tipo;
$$;

--
-- Name: FUNCTION alertas_abiertas(p_codigo_serie text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.alertas_abiertas(p_codigo_serie text) IS 'Alertas abiertas de una serie, para mostrarlas junto a la cifra';

--
-- Name: PROCEDURE cerrar_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON PROCEDURE oficial.cerrar_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text) IS 'Cierra una alerta abierta y deja su evento con quién y por qué';

--
-- Name: detalle_observaciones(uuid[]); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.detalle_observaciones(p_ids uuid[]) RETURNS TABLE(observacion_id uuid, codigo_serie text, nombre_serie text, fuente text, periodo text, territorio text, valor numeric, marcas text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT o.id, s.codigo, s.nombre, p.nombre, o.periodo, o.territorio, o.valor, o.marcas
    FROM oficial.observacion o
    JOIN oficial.serie s ON s.id = o.serie_id
    JOIN oficial.fuente p ON p.id = s.fuente_productora_id
    WHERE o.id = ANY (p_ids);
$$;

--
-- Name: FUNCTION detalle_observaciones(p_ids uuid[]); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.detalle_observaciones(p_ids uuid[]) IS 'Serie, fuente, periodo y valor de unas observaciones (evidencia)';

--
-- Name: esta_aceptada(uuid); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.esta_aceptada(p_observacion_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT EXISTS (
        SELECT 1 FROM oficial.observacion o
        WHERE o.id = p_observacion_id
          AND o.estado = 'aceptada'
          AND NOT EXISTS (
              SELECT 1 FROM oficial.observacion n
              WHERE n.serie_id = o.serie_id AND n.periodo = o.periodo
                AND n.territorio = o.territorio AND n.secuencia > o.secuencia)
    );
$$;

--
-- Name: FUNCTION esta_aceptada(p_observacion_id uuid); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.esta_aceptada(p_observacion_id uuid) IS 'Verdadero si la observación es la versión vigente de su periodo y está aceptada';

--
-- Name: notas_en(text, text); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.notas_en(p_codigo_serie text, p_periodo text) RETURNS TABLE(clave_nota text, tipo text, estado text, contenido jsonb)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT n.clave_nota, n.tipo, n.estado, n.contenido
    FROM oficial.nota_serie n JOIN oficial.serie s ON s.id = n.serie_id
    WHERE s.codigo = p_codigo_serie
      AND (n.vigente_desde IS NULL OR n.vigente_desde <= p_periodo)
      AND (n.vigente_hasta IS NULL OR p_periodo <= n.vigente_hasta || '-99')
    ORDER BY n.clave_nota;
$$;

--
-- Name: FUNCTION notas_en(p_codigo_serie text, p_periodo text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.notas_en(p_codigo_serie text, p_periodo text) IS 'Notas de una serie vigentes en un periodo';

--
-- Name: observacion_en(text, text, text); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.observacion_en(p_codigo_serie text, p_periodo text, p_territorio text) RETURNS TABLE(observacion_id uuid, periodo text, territorio text, valor numeric, marcas text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT * FROM oficial.observaciones_vigentes(p_codigo_serie, p_periodo, p_periodo) v
    WHERE v.territorio = p_territorio;
$$;

--
-- Name: FUNCTION observacion_en(p_codigo_serie text, p_periodo text, p_territorio text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.observacion_en(p_codigo_serie text, p_periodo text, p_territorio text) IS 'El valor vigente de un periodo y territorio, o nada (y entonces no hay dato comparable)';

--
-- Name: observaciones_vigentes(text, text, text); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text) RETURNS TABLE(observacion_id uuid, periodo text, territorio text, valor numeric, marcas text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT ultima.id, ultima.periodo, ultima.territorio, ultima.valor, ultima.marcas
    FROM (
        SELECT DISTINCT ON (o.periodo, o.territorio) o.*
        FROM oficial.observacion o
        JOIN oficial.serie s ON s.id = o.serie_id
        WHERE s.codigo = p_codigo_serie AND s.aprobada
          AND o.periodo BETWEEN p_desde AND p_hasta
        ORDER BY o.periodo, o.territorio, o.secuencia DESC
    ) AS ultima
    WHERE ultima.estado = 'aceptada'
    ORDER BY ultima.periodo, ultima.territorio;
$$;

--
-- Name: FUNCTION observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text) IS 'Valor vigente y aceptado de cada periodo de una serie aprobada, entre dos periodos';

--
-- Name: PROCEDURE reabrir_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON PROCEDURE oficial.reabrir_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text) IS 'Reabre una alerta cerrada y deja su evento con quién y por qué';

--
-- Name: serie_aprobada(text); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.serie_aprobada(p_codigo text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT coalesce((SELECT s.aprobada FROM oficial.serie s WHERE s.codigo = p_codigo), false);
$$;

--
-- Name: FUNCTION serie_aprobada(p_codigo text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.serie_aprobada(p_codigo text) IS 'Verdadero si la serie existe y su ficha está aprobada';

--
-- Name: series_candidatas(text, text); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.series_candidatas(p_indicador text, p_variante text) RETURNS TABLE(codigo text, nombre text, frecuencia text, fuente text, directa_del_productor boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT s.codigo, s.nombre, s.frecuencia, p.nombre, s.fuente_productora_id = s.fuente_canal_id
    FROM oficial.serie s
    JOIN oficial.indicador i ON i.id = s.indicador_id
    JOIN oficial.fuente p ON p.id = s.fuente_productora_id
    WHERE i.codigo = p_indicador AND s.variante = p_variante AND s.aprobada
    ORDER BY (s.fuente_productora_id = s.fuente_canal_id) DESC, s.codigo;
$$;

--
-- Name: FUNCTION series_candidatas(p_indicador text, p_variante text); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.series_candidatas(p_indicador text, p_variante text) IS 'Series aprobadas para un indicador y una variante; primero la que viene directa del productor';

--
-- Name: series_publicas(); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.series_publicas() RETURNS TABLE(codigo text, otros_canales jsonb)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    WITH ordenadas AS (
        SELECT s.codigo, s.indicador_id, s.variante, s.geografia, c.nombre AS canal,
               row_number() OVER (PARTITION BY s.indicador_id, s.variante, s.geografia
                                  ORDER BY (s.fuente_productora_id = s.fuente_canal_id) DESC, s.codigo) AS orden
        FROM oficial.serie s JOIN oficial.fuente c ON c.id = s.fuente_canal_id
        WHERE s.aprobada)
    SELECT p.codigo,
           coalesce((SELECT jsonb_agg(jsonb_build_object('codigo', o.codigo, 'canal', o.canal) ORDER BY o.codigo)
                     FROM ordenadas o
                     WHERE o.indicador_id = p.indicador_id AND o.variante = p.variante
                       AND o.geografia = p.geografia AND o.orden > 1), '[]')
    FROM ordenadas p WHERE p.orden = 1;
$$;

--
-- Name: FUNCTION series_publicas(); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.series_publicas() IS 'Una serie por indicador, variante y territorio (la directa del productor primero) y los otros canales de la misma serie';

--
-- Name: _cambiar_rol(uuid, uuid, text, text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social._cambiar_rol(p_actor uuid, p_usuario uuid, p_rol text, p_motivo text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_anterior text;
BEGIN
    SELECT rol INTO v_anterior FROM social.usuario WHERE id = p_usuario AND estado = 'activo' FOR UPDATE;
    IF v_anterior IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    IF v_anterior = p_rol THEN
        RAISE EXCEPTION 'rol_sin_cambio: la cuenta ya tiene ese rol';
    END IF;
    PERFORM set_config('parrhesia.cambio_rol', 'procedimiento', true);   -- solo dentro de esta transacción
    UPDATE social.usuario SET rol = p_rol WHERE id = p_usuario;
    INSERT INTO social.cambio_rol (usuario_id, rol_anterior, rol_nuevo, actor_id, motivo)
    VALUES (p_usuario, v_anterior, p_rol, p_actor, p_motivo);
    PERFORM set_config('parrhesia.cambio_rol', '', true);
END;
$$;

--
-- Name: FUNCTION _cambiar_rol(p_actor uuid, p_usuario uuid, p_rol text, p_motivo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social._cambiar_rol(p_actor uuid, p_usuario uuid, p_rol text, p_motivo text) IS 'Cambio de rol con su registro; la usan solo los dos procedimientos';

--
-- Name: acceso_bloqueado(text, text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.acceso_bloqueado(p_correo text, p_origen text) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
    SELECT (SELECT count(*) FROM social.intento_acceso
            WHERE correo = lower(trim(p_correo)) AND NOT exito AND creado_en > now() - interval '15 minutes') >= 5
        OR (SELECT count(*) FROM social.intento_acceso
            WHERE origen = p_origen AND NOT exito AND creado_en > now() - interval '15 minutes') >= 20;
$$;

--
-- Name: FUNCTION acceso_bloqueado(p_correo text, p_origen text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.acceso_bloqueado(p_correo text, p_origen text) IS 'Verdadero tras 5 fallos de un correo o 20 de un origen en 15 minutos';

--
-- Name: PROCEDURE actualizar_perfil(IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.actualizar_perfil(IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text) IS 'Cambia nombre visible, nombre de usuario y biografía de la propia cuenta';

--
-- Name: PROCEDURE asignar_papel(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.asignar_papel(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text) IS 'cambia el papel de un integrante, con bitácora';

--
-- Name: PROCEDURE asignar_rol(IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.asignar_rol(IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text) IS 'Un administrador cambia el rol de una cuenta, con motivo en la bitácora';

--
-- Name: PROCEDURE asignar_rol_consola(IN p_usuario uuid, IN p_rol text, IN p_motivo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.asignar_rol_consola(IN p_usuario uuid, IN p_rol text, IN p_motivo text) IS 'Cambio de rol desde la consola del dueño de la base (primer administrador, pruebas). Ningún servicio tiene permiso';

--
-- Name: buscar_usuarios(text, uuid, integer); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.buscar_usuarios(p_texto text, p_yo uuid DEFAULT NULL::uuid, p_limite integer DEFAULT 20) RETURNS TABLE(id uuid, nombre_usuario text, nombre_visible text, foto text, biografia text, seguidores bigint, lo_sigo boolean)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    WITH q AS (SELECT lower(trim(both '@ ' FROM p_texto)) AS t)
    SELECT u.id, u.nombre_usuario, u.nombre_visible, u.foto, u.biografia,
           (SELECT count(*) FROM social.seguimiento s WHERE s.seguido_id = u.id),
           p_yo IS NOT NULL AND EXISTS (SELECT 1 FROM social.seguimiento s WHERE s.seguidor_id = p_yo AND s.seguido_id = u.id)
    FROM social.usuario u, q
    WHERE u.estado = 'activo' AND length(q.t) >= 2
      AND (u.nombre_usuario LIKE q.t || '%' OR lower(u.nombre_visible) LIKE '%' || q.t || '%'
           OR util.similarity(u.nombre_usuario, q.t) > 0.3 OR util.similarity(lower(u.nombre_visible), q.t) > 0.3)
    ORDER BY (u.nombre_usuario LIKE q.t || '%' OR lower(u.nombre_visible) LIKE q.t || '%') DESC,
             greatest(util.similarity(u.nombre_usuario, q.t), util.similarity(lower(u.nombre_visible), q.t)) DESC,
             u.nombre_usuario
    LIMIT least(greatest(p_limite, 1), 50);
$$;

--
-- Name: FUNCTION buscar_usuarios(p_texto text, p_yo uuid, p_limite integer); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.buscar_usuarios(p_texto text, p_yo uuid, p_limite integer) IS 'Personas por nombre, solo cuentas activas y datos públicos';

--
-- Name: PROCEDURE cambiar_clave(IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.cambiar_clave(IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer) IS 'Cambia la contraseña y cierra las otras sesiones';

--
-- Name: PROCEDURE cambiar_correo(IN p_usuario_id uuid, IN p_correo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.cambiar_correo(IN p_usuario_id uuid, IN p_correo text) IS 'Cambia el correo (la API exige antes la contraseña actual)';

--
-- Name: PROCEDURE cerrar_sesion(IN p_jti uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.cerrar_sesion(IN p_jti uuid) IS 'revoca la sesión al salir';

--
-- Name: PROCEDURE configurar_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.configurar_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text) IS 'cambia nombre, descripción, reglas o privacidad (solo administradores), con bitácora';

--
-- Name: contenido_tendencia(text, timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.contenido_tendencia(p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone) RETURNS TABLE(tipo text, id uuid, fecha timestamp with time zone)
    LANGUAGE sql STABLE
    AS $$
    SELECT 'declaracion', d.id, d.dicha_el::timestamptz
    FROM social.declaracion d
    JOIN social.declaracion_etiqueta de ON de.declaracion_id = d.id
    JOIN social.etiqueta e ON e.id = de.etiqueta_id
    WHERE e.nombre = lower(p_etiqueta)
    UNION ALL
    SELECT 'publicacion', p.id, p.creado_en
    FROM social.publicacion p
    JOIN social.publicacion_etiqueta pe ON pe.publicacion_id = p.id
    JOIN social.etiqueta e ON e.id = pe.etiqueta_id
    WHERE e.nombre = lower(p_etiqueta) AND p.estado = 'visible'
      AND p.creado_en >= p_desde AND p.creado_en < p_hasta
    ORDER BY 1, 3 DESC;
$$;

--
-- Name: FUNCTION contenido_tendencia(p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.contenido_tendencia(p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone) IS 'Declaraciones y publicaciones de una etiqueta, para la página de la tendencia';

--
-- Name: PROCEDURE crear_comunidad(IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.crear_comunidad(IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid) IS 'crea la comunidad y hace administrador a quien la crea, en una transacción';

--
-- Name: PROCEDURE crear_figura(IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.crear_figura(IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid) IS 'crea una figura pública con sus fuentes, con bitácora';

--
-- Name: declaracion_existe(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.declaracion_existe(p_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT EXISTS (SELECT 1 FROM social.declaracion WHERE id = p_id);
$$;

--
-- Name: FUNCTION declaracion_existe(p_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.declaracion_existe(p_id uuid) IS 'Si existe la declaración de una figura pública (SECURITY DEFINER, para verificación)';

--
-- Name: PROCEDURE dejar_de_seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.dejar_de_seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid) IS 'deja de seguir; deja el evento en el outbox';

--
-- Name: PROCEDURE desactivar_cuenta(IN p_usuario_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.desactivar_cuenta(IN p_usuario_id uuid) IS 'Desactiva la propia cuenta y cierra todas sus sesiones';

--
-- Name: PROCEDURE editar_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.editar_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text) IS 'edita una figura pública guardando antes y después en la bitácora';

--
-- Name: PROCEDURE entrar_a_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.entrar_a_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text) IS 'entra a una pública o deja solicitud en una privada';

--
-- Name: estadisticas_usuario(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.estadisticas_usuario(p_usuario_id uuid) RETURNS TABLE(seguidores bigint, seguidos bigint, publicaciones bigint)
    LANGUAGE sql STABLE
    AS $$
    SELECT (SELECT count(*) FROM social.seguimiento WHERE seguido_id = p_usuario_id),
           (SELECT count(*) FROM social.seguimiento WHERE seguidor_id = p_usuario_id),
           (SELECT count(*) FROM social.publicacion WHERE autor_id = p_usuario_id AND estado = 'visible');
$$;

--
-- Name: FUNCTION estadisticas_usuario(p_usuario_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.estadisticas_usuario(p_usuario_id uuid) IS 'Seguidores, seguidos y publicaciones visibles de un usuario';

--
-- Name: eventos_pendientes(text, text[], integer); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer DEFAULT 100) RETURNS SETOF social.evento_salida
    LANGUAGE sql STABLE
    AS $$
    SELECT e.* FROM social.evento_salida e
    WHERE e.tipo_evento = ANY (p_tipos)
      AND NOT EXISTS (SELECT 1 FROM social.entrega_evento d
                      WHERE d.evento_id = e.id AND d.consumidor = p_consumidor)
    ORDER BY e.id
    LIMIT p_limite;
$$;

--
-- Name: FUNCTION eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) IS 'Eventos del outbox que un consumidor aún no ha procesado';

--
-- Name: PROCEDURE expulsar_de_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.expulsar_de_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text) IS 'un moderador o administrador expulsa a alguien, con motivo y bitácora';

--
-- Name: extraer_etiquetas(text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.extraer_etiquetas(p_texto text) RETURNS text[]
    LANGUAGE sql IMMUTABLE
    AS $_$
    SELECT coalesce(array_agg(etiqueta ORDER BY posicion), '{}')
    FROM (
        SELECT etiqueta, min(posicion) AS posicion
        FROM (
            SELECT lower(m[1]) AS etiqueta, n AS posicion
            FROM regexp_matches(util.texto_plano(p_texto), '#([[:alnum:]_]+)', 'g') WITH ORDINALITY AS r(m, n)
        ) AS todas
        WHERE etiqueta ~ '^[a-z0-9_áéíóúñü]{1,50}$'
        GROUP BY etiqueta
        ORDER BY min(posicion)
        LIMIT 10
    ) AS primeras;
$_$;

--
-- Name: FUNCTION extraer_etiquetas(p_texto text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.extraer_etiquetas(p_texto text) IS 'Las #etiquetas de un texto, en minúsculas y sin repetir (máximo 10)';

--
-- Name: extraer_menciones(text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.extraer_menciones(p_texto text) RETURNS text[]
    LANGUAGE sql IMMUTABLE
    AS $$
    SELECT coalesce(array_agg(nombre ORDER BY posicion), '{}')
    FROM (
        SELECT nombre, min(posicion) AS posicion
        FROM (
            SELECT lower(m[1]) AS nombre, n AS posicion
            FROM regexp_matches(util.texto_plano(p_texto), '(?:^|[^[:alnum:]_])@([A-Za-z0-9_]{3,30})', 'g')
                 WITH ORDINALITY AS r(m, n)
        ) AS todas
        GROUP BY nombre
        ORDER BY min(posicion)
        LIMIT 10
    ) AS primeras;
$$;

--
-- Name: FUNCTION extraer_menciones(p_texto text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.extraer_menciones(p_texto text) IS 'Los @usuarios mencionados en un texto, en minúsculas y sin repetir (máximo 10)';

--
-- Name: figura_existe(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.figura_existe(p_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT EXISTS (SELECT 1 FROM social.figura_publica WHERE id = p_id);
$$;

--
-- Name: FUNCTION figura_existe(p_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.figura_existe(p_id uuid) IS 'Si existe la figura pública (SECURITY DEFINER, para temas)';

--
-- Name: figuras_parecidas(text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.figuras_parecidas(p_nombre text) RETURNS TABLE(id uuid, nombre_completo text, cargo text, parecido real)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT f.id, f.nombre_completo, f.cargo, util.similarity(util.nombre_comparable(f.nombre_completo), util.nombre_comparable(p_nombre))
    FROM social.figura_publica f
    WHERE length(trim(p_nombre)) >= 3
      AND util.similarity(util.nombre_comparable(f.nombre_completo), util.nombre_comparable(p_nombre)) > 0.35
    ORDER BY 4 DESC LIMIT 5;
$$;

--
-- Name: FUNCTION figuras_parecidas(p_nombre text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.figuras_parecidas(p_nombre text) IS 'Figuras con nombre parecido (trigramas), para avisar de duplicados antes de crear una';

--
-- Name: PROCEDURE fijar_foto(IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.fijar_foto(IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text) IS 'Pone o quita (NULL) la foto; devuelve la anterior';

--
-- Name: PROCEDURE fijar_foto_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.fijar_foto_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text) IS 'cambia la foto de una figura pública, con bitácora';

--
-- Name: PROCEDURE fijar_imagen_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.fijar_imagen_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text) IS 'cambia la imagen de la comunidad, con bitácora';

--
-- Name: PROCEDURE fijar_publicacion(IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.fijar_publicacion(IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean) IS 'fija o suelta una publicación en su comunidad';

--
-- Name: hilo(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.hilo(p_publicacion_id uuid) RETURNS TABLE(id uuid, responde_a_id uuid, autor_id uuid, profundidad integer, ruta uuid[], estado text, creado_en timestamp with time zone)
    LANGUAGE sql STABLE
    AS $$
    WITH RECURSIVE arbol AS (
        SELECT p.id, p.responde_a_id, p.autor_id, 0 AS profundidad, ARRAY[p.id] AS ruta, p.estado, p.creado_en
        FROM social.publicacion p
        WHERE p.id = p_publicacion_id
        UNION ALL
        SELECT r.id, r.responde_a_id, r.autor_id, a.profundidad + 1, a.ruta || r.id, r.estado, r.creado_en
        FROM social.publicacion r
        JOIN arbol a ON r.responde_a_id = a.id
        WHERE a.profundidad < 50
    )
    SELECT * FROM arbol ORDER BY ruta;
$$;

--
-- Name: FUNCTION hilo(p_publicacion_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.hilo(p_publicacion_id uuid) IS 'Árbol completo de respuestas de una publicación (WITH RECURSIVE), en orden de lectura';

--
-- Name: PROCEDURE iniciar_sesion(IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.iniciar_sesion(IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone) IS 'crea la sesión de una cuenta activa';

--
-- Name: PROCEDURE marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) IS 'un consumidor (grafo o verificación) marca eventos del outbox como procesados';

--
-- Name: mi_papel(uuid, uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.mi_papel(p_comunidad_id uuid, p_usuario_id uuid) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT papel FROM social.integrante WHERE comunidad_id = p_comunidad_id AND usuario_id = p_usuario_id;
$$;

--
-- Name: FUNCTION mi_papel(p_comunidad_id uuid, p_usuario_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.mi_papel(p_comunidad_id uuid, p_usuario_id uuid) IS 'Papel de una persona en una comunidad (o nada si no es integrante)';

--
-- Name: nombre_usuario_disponible(text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.nombre_usuario_disponible(p_nombre text) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $_$
    SELECT CASE
        WHEN lower(trim(p_nombre)) !~ '^[a-z0-9_]{3,30}$' THEN 'invalido'
        WHEN social.resolver_nombre(p_nombre) IS NOT NULL THEN 'en_uso'
        ELSE 'disponible' END;
$_$;

--
-- Name: FUNCTION nombre_usuario_disponible(p_nombre text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.nombre_usuario_disponible(p_nombre text) IS 'Disponibilidad de un nombre de usuario, para validar mientras se escribe';

--
-- Name: PROCEDURE proponer_figura(IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.proponer_figura(IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid) IS 'cualquier persona propone una figura pública para revisión';

--
-- Name: publicacion_existe(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.publicacion_existe(p_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT EXISTS (SELECT 1 FROM social.publicacion WHERE id = p_id);
$$;

--
-- Name: FUNCTION publicacion_existe(p_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.publicacion_existe(p_id uuid) IS 'Si existe la publicación. La usa verificación sin tener permiso sobre social (SECURITY DEFINER)';

--
-- Name: PROCEDURE publicar(IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.publicar(IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid) IS 'Publica, responde o comparte, con etiquetas y menciones, en una sola transacción';

--
-- Name: PROCEDURE publicar_en_comunidad(IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.publicar_en_comunidad(IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid) IS 'publica dentro de una comunidad (llama a publicar)';

--
-- Name: puede(uuid, uuid, text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.puede(p_comunidad_id uuid, p_usuario_id uuid, p_accion text) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT CASE p_accion
        WHEN 'ver' THEN c.privacidad = 'publica' OR i.papel IS NOT NULL
        WHEN 'publicar' THEN i.papel IS NOT NULL
        WHEN 'moderar' THEN i.papel IN ('moderador', 'administrador')
        WHEN 'gestionar_integrantes' THEN i.papel IN ('gestor', 'administrador')
        WHEN 'configurar' THEN i.papel = 'administrador'
        WHEN 'asignar_papeles' THEN i.papel = 'administrador'
        ELSE false END
    FROM social.comunidad c
    LEFT JOIN social.integrante i ON i.comunidad_id = c.id AND i.usuario_id = p_usuario_id
         AND social.rol_usuario(p_usuario_id) IS NOT NULL            -- solo cuentas activas
    WHERE c.id = p_comunidad_id;
$$;

--
-- Name: FUNCTION puede(p_comunidad_id uuid, p_usuario_id uuid, p_accion text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.puede(p_comunidad_id uuid, p_usuario_id uuid, p_accion text) IS 'Permisos dentro de una comunidad según el papel';

--
-- Name: puede_gestionar_figuras(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.puede_gestionar_figuras(p_usuario uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT coalesce(social.rol_usuario(p_usuario) IN ('verificador', 'admin'), false);
$$;

--
-- Name: FUNCTION puede_gestionar_figuras(p_usuario uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.puede_gestionar_figuras(p_usuario uuid) IS 'Si la cuenta puede crear o editar figuras públicas (verificador o admin)';

--
-- Name: puede_ver_publicacion(uuid, uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT p.comunidad_id IS NULL OR coalesce(social.puede(p.comunidad_id, p_usuario_id, 'ver'), false)
    FROM social.publicacion p WHERE p.id = p_publicacion_id;
$$;

--
-- Name: FUNCTION puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid) IS 'Visibilidad de una publicación (las de comunidades privadas, solo para integrantes)';

--
-- Name: PROCEDURE quitar_reaccion(IN p_publicacion_id uuid, IN p_usuario_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.quitar_reaccion(IN p_publicacion_id uuid, IN p_usuario_id uuid) IS 'quita la reacción; el contador baja por trigger';

--
-- Name: PROCEDURE reaccionar(IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.reaccionar(IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text) IS 'me gusta o útil sobre una publicación visible que la persona puede ver; una por persona';

--
-- Name: PROCEDURE registrar_declaracion(IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.registrar_declaracion(IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid) IS 'Registra lo que dijo una figura pública, con su fuente y sus temas';

--
-- Name: PROCEDURE registrar_intento_acceso(IN p_correo text, IN p_origen text, IN p_exito boolean); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.registrar_intento_acceso(IN p_correo text, IN p_origen text, IN p_exito boolean) IS 'anota un intento de inicio de sesión y avisa si hay que pausar el acceso por fallos';

--
-- Name: PROCEDURE registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb) IS 'guarda las tendencias de una ventana calculadas en el grafo; valida mínimo de autores y diversidad';

--
-- Name: PROCEDURE registrar_usuario(IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.registrar_usuario(IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid) IS 'Crea una cuenta; los duplicados los rechazan las restricciones únicas';

--
-- Name: resolver_nombre(text); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.resolver_nombre(p_nombre text) RETURNS uuid
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT coalesce(
        (SELECT id FROM social.usuario WHERE nombre_usuario = lower(trim(p_nombre))),
        (SELECT usuario_id FROM social.nombre_anterior WHERE nombre = lower(trim(p_nombre))));
$$;

--
-- Name: FUNCTION resolver_nombre(p_nombre text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.resolver_nombre(p_nombre text) IS 'Id de la cuenta de un nombre de usuario actual o anterior';

--
-- Name: PROCEDURE resolver_propuesta_figura(IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.resolver_propuesta_figura(IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid) IS 'un verificador acepta o rechaza una propuesta de figura';

--
-- Name: PROCEDURE resolver_solicitud(IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.resolver_solicitud(IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text) IS 'acepta o rechaza una solicitud de ingreso, con bitácora';

--
-- Name: PROCEDURE retirar_publicacion(IN p_publicacion_id uuid, IN p_actor_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.retirar_publicacion(IN p_publicacion_id uuid, IN p_actor_id uuid) IS 'Retira una publicación (no se borra: decisión 6)';

--
-- Name: rol_usuario(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.rol_usuario(p_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT rol FROM social.usuario WHERE id = p_id AND estado = 'activo';
$$;

--
-- Name: FUNCTION rol_usuario(p_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.rol_usuario(p_id uuid) IS 'Rol de una cuenta (usuario, verificador o admin); la usan verificación y temas para validar permisos';

--
-- Name: PROCEDURE salir_de_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.salir_de_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid) IS 'sale de la comunidad (el último administrador no puede)';

--
-- Name: PROCEDURE seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON PROCEDURE social.seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid) IS 'una persona empieza a seguir a otra (no a sí misma); deja el evento en el outbox';

--
-- Name: sesion_activa(uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.sesion_activa(p_jti uuid) RETURNS TABLE(usuario_id uuid, nombre_usuario text, rol text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT u.id, u.nombre_usuario, u.rol
    FROM social.sesion s JOIN social.usuario u ON u.id = s.usuario_id
    WHERE s.jti = p_jti AND s.revocada_en IS NULL AND s.vence_en > now() AND u.estado = 'activo';
$$;

--
-- Name: FUNCTION sesion_activa(p_jti uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.sesion_activa(p_jti uuid) IS 'Usuario y rol de una sesión vigente; nada si venció, se revocó o la cuenta no está activa';

--
-- Name: tendencias_basicas(timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.tendencias_basicas(p_desde timestamp with time zone, p_hasta timestamp with time zone) RETURNS TABLE(etiqueta text, total_publicaciones bigint, total_autores bigint)
    LANGUAGE sql STABLE
    AS $$
    SELECT e.nombre, count(DISTINCT p.id), count(DISTINCT p.autor_id)
    FROM social.etiqueta e
    JOIN social.publicacion_etiqueta pe ON pe.etiqueta_id = e.id
    JOIN social.publicacion p ON p.id = pe.publicacion_id
    JOIN social.usuario u ON u.id = p.autor_id
    LEFT JOIN social.comunidad c ON c.id = p.comunidad_id
    WHERE p.creado_en >= p_desde AND p.creado_en < p_hasta
      AND p.estado = 'visible'
      AND u.estado = 'activo'
      AND u.creado_en < p_desde - interval '7 days'          -- las cuentas nuevas no cuentan
      AND coalesce(c.privacidad, 'publica') = 'publica'      -- lo privado no sale de su comunidad
    GROUP BY e.nombre
    HAVING count(DISTINCT p.autor_id) >= 3
    ORDER BY count(DISTINCT p.autor_id) DESC, count(DISTINCT p.id) DESC, e.nombre
    LIMIT 10;
$$;

--
-- Name: FUNCTION tendencias_basicas(p_desde timestamp with time zone, p_hasta timestamp with time zone); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.tendencias_basicas(p_desde timestamp with time zone, p_hasta timestamp with time zone) IS 'Tendencias sin diversidad, para cuando el grafo no está disponible';

--
-- Name: texto_para_verificar(text, uuid); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.texto_para_verificar(p_tipo text, p_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT CASE p_tipo
        WHEN 'publicacion' THEN (SELECT coalesce(util.texto_plano(texto), '') FROM social.publicacion
                                 WHERE id = p_id AND estado = 'visible')
        WHEN 'declaracion' THEN (SELECT texto FROM social.declaracion WHERE id = p_id)
    END;
$$;

--
-- Name: FUNCTION texto_para_verificar(p_tipo text, p_id uuid); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.texto_para_verificar(p_tipo text, p_id uuid) IS 'Texto plano que lee la verificación: vacío si la publicación visible no tiene texto (compartida sin comentario), NULL si fue retirada';

--
-- Name: actividad_tema(uuid, integer); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.actividad_tema(p_tema_id uuid, p_tramos integer DEFAULT 8) RETURNS TABLE(tramo integer, desde timestamp with time zone, articulos integer)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    WITH t AS (
        SELECT ventana_inicio, ventana_fin FROM temas.tema WHERE id = p_tema_id
    ), conteo AS (
        SELECT greatest(1, least(p_tramos, width_bucket(
                   extract(epoch FROM a.publicado_en),
                   extract(epoch FROM t.ventana_inicio), extract(epoch FROM t.ventana_fin), p_tramos))) AS tramo,
               count(*)::integer AS articulos
        FROM t
        JOIN temas.tema_articulo ta ON ta.tema_id = p_tema_id
        JOIN temas.articulo a ON a.id = ta.articulo_id
        GROUP BY 1
    )
    SELECT n, t.ventana_inicio + (t.ventana_fin - t.ventana_inicio) * (n - 1) / p_tramos, coalesce(c.articulos, 0)
    FROM t CROSS JOIN generate_series(1, p_tramos) AS n
    LEFT JOIN conteo c ON c.tramo = n
    WHERE p_tramos BETWEEN 1 AND 48
    ORDER BY n;
$$;

--
-- Name: FUNCTION actividad_tema(p_tema_id uuid, p_tramos integer); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.actividad_tema(p_tema_id uuid, p_tramos integer) IS 'Artículos de un tema por tramo de su ventana; la suma es el total del tema';

--
-- Name: articulos_ventana(timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.articulos_ventana(p_desde timestamp with time zone, p_hasta timestamp with time zone) RETURNS TABLE(articulo_id uuid, medio text, titulo text, resumen text, publicado_en timestamp with time zone)
    LANGUAGE sql STABLE
    AS $$
    SELECT a.id, m.nombre, a.titulo, a.resumen, a.publicado_en
    FROM temas.articulo a JOIN temas.medio m ON m.id = a.medio_id
    WHERE a.publicado_en >= p_desde AND a.publicado_en < p_hasta
    ORDER BY a.publicado_en;
$$;

--
-- Name: FUNCTION articulos_ventana(p_desde timestamp with time zone, p_hasta timestamp with time zone); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.articulos_ventana(p_desde timestamp with time zone, p_hasta timestamp with time zone) IS 'Artículos de una ventana: la entrada de la agrupación en temas';

--
-- Name: buscar_figura(text); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.buscar_figura(p_actor text) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT CASE WHEN count(*) = 1 THEN min(f.id::text)::uuid END
    FROM social.figura_publica f
    WHERE translate(lower(f.nombre_completo), 'áéíóúüñ', 'aeiouun')
        = translate(lower(trim(p_actor)), 'áéíóúüñ', 'aeiouun');
$$;

--
-- Name: FUNCTION buscar_figura(p_actor text); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.buscar_figura(p_actor text) IS 'Liga un actor a una figura registrada solo si el nombre coincide exactamente';

--
-- Name: cobertura_tema(uuid); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.cobertura_tema(p_tema_id uuid) RETURNS TABLE(medio text, articulos integer, primero timestamp with time zone)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
    SELECT m.nombre, count(*)::integer, min(a.publicado_en)
    FROM temas.tema_articulo ta
    JOIN temas.articulo a ON a.id = ta.articulo_id
    JOIN temas.medio m ON m.id = a.medio_id
    WHERE ta.tema_id = p_tema_id
    GROUP BY m.nombre
    ORDER BY min(a.publicado_en), m.nombre;
$$;

--
-- Name: FUNCTION cobertura_tema(p_tema_id uuid); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.cobertura_tema(p_tema_id uuid) IS 'Medios que cubren un tema: artículos de cada uno y hora del primero';

--
-- Name: PROCEDURE configurar_medio(IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON PROCEDURE temas.configurar_medio(IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean) IS 'registra o actualiza un medio de noticias y su canal';

--
-- Name: declaracion_existe(uuid); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.declaracion_existe(p_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT EXISTS (SELECT 1 FROM temas.declaracion_reportada WHERE id = p_id);
$$;

--
-- Name: FUNCTION declaracion_existe(p_id uuid); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.declaracion_existe(p_id uuid) IS 'Si existe la declaración reportada (SECURITY DEFINER, para verificación)';

--
-- Name: eventos_pendientes(text, text[], integer); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer DEFAULT 100) RETURNS SETOF temas.evento_salida
    LANGUAGE sql STABLE
    AS $$
    SELECT e.* FROM temas.evento_salida e
    WHERE e.tipo_evento = ANY (p_tipos)
      AND NOT EXISTS (SELECT 1 FROM temas.entrega_evento d WHERE d.evento_id = e.id AND d.consumidor = p_consumidor)
    ORDER BY e.id
    LIMIT p_limite;
$$;

--
-- Name: FUNCTION eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) IS 'Eventos del outbox de temas que un consumidor todavía no procesó, en orden';

--
-- Name: imagen_vigente(uuid); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.imagen_vigente(p_tema_id uuid) RETURNS TABLE(url text, autor text, url_autor text, url_foto text, color text)
    LANGUAGE sql STABLE
    AS $$
    SELECT url, autor, url_autor, url_foto, color FROM temas.imagen_tema
    WHERE tema_id = p_tema_id ORDER BY buscada_en DESC LIMIT 1;
$$;

--
-- Name: FUNCTION imagen_vigente(p_tema_id uuid); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.imagen_vigente(p_tema_id uuid) IS 'La imagen más reciente de un tema del día';

--
-- Name: PROCEDURE marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON PROCEDURE temas.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) IS 'un consumidor marca eventos del outbox de temas como procesados';

--
-- Name: pagina_tema(uuid); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.pagina_tema(p_tema_id uuid) RETURNS TABLE(tipo text, id uuid, medio text, titulo text, url text, publicado_en timestamp with time zone, actor text, figura_id uuid, texto_citado text)
    LANGUAGE sql STABLE
    AS $$
    SELECT 'articulo', a.id, m.nombre, a.titulo, a.url, a.publicado_en, NULL, NULL::uuid, NULL
    FROM temas.tema_articulo ta
    JOIN temas.articulo a ON a.id = ta.articulo_id
    JOIN temas.medio m ON m.id = a.medio_id
    WHERE ta.tema_id = p_tema_id
    UNION ALL
    SELECT 'declaracion', d.id, m.nombre, a.titulo, a.url, a.publicado_en, d.actor, d.figura_id, d.texto_citado
    FROM temas.tema_articulo ta
    JOIN temas.declaracion_reportada d ON d.articulo_id = ta.articulo_id
    JOIN temas.articulo a ON a.id = d.articulo_id
    JOIN temas.medio m ON m.id = a.medio_id
    WHERE ta.tema_id = p_tema_id
    ORDER BY 1, 6 DESC;
$$;

--
-- Name: FUNCTION pagina_tema(p_tema_id uuid); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.pagina_tema(p_tema_id uuid) IS 'Artículos y declaraciones reportadas de un tema';

--
-- Name: PROCEDURE registrar_articulos(IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON PROCEDURE temas.registrar_articulos(IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer) IS 'Guarda los artículos nuevos de un medio, todos en una transacción';

--
-- Name: PROCEDURE registrar_declaraciones(IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON PROCEDURE temas.registrar_declaraciones(IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer) IS 'Guarda las declaraciones con cifras de un artículo; si una cita no es textual, no queda ninguna';

--
-- Name: PROCEDURE registrar_imagen_tema(IN p_tema_id uuid, IN p_version text, IN p_datos jsonb); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON PROCEDURE temas.registrar_imagen_tema(IN p_tema_id uuid, IN p_version text, IN p_datos jsonb) IS 'Guarda la imagen (o la búsqueda sin resultado) de un tema para una versión de la búsqueda; idempotente';

--
-- Name: PROCEDURE registrar_temas(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON PROCEDURE temas.registrar_temas(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer) IS 'Guarda los temas de una ventana: la base cuenta medios, descarta y ordena; todo o nada';

--
-- Name: temas_actuales(); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.temas_actuales() RETURNS TABLE(tema_id uuid, posicion smallint, titulo text, etiqueta text, total_medios integer, total_articulos integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone)
    LANGUAGE sql STABLE
    AS $$
    SELECT t.id, t.posicion, t.titulo, t.etiqueta, t.total_medios, t.total_articulos, t.ventana_inicio, t.ventana_fin
    FROM temas.tema t
    WHERE (t.ventana_inicio, t.ventana_fin) = (
        SELECT ventana_inicio, ventana_fin FROM temas.tema ORDER BY ventana_fin DESC, ventana_inicio DESC LIMIT 1)
    ORDER BY t.posicion;
$$;

--
-- Name: FUNCTION temas_actuales(); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.temas_actuales() IS 'Los temas del día de la última ventana calculada';

--
-- Name: temas_sin_imagen(text); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.temas_sin_imagen(p_version text) RETURNS TABLE(tema_id uuid, titulo text, etiqueta text, reutilizable jsonb)
    LANGUAGE sql STABLE
    AS $$
    SELECT t.tema_id, t.titulo, t.etiqueta,
           (SELECT to_jsonb(i) - 'tema_id' - 'buscada_en' - 'version' FROM temas.imagen_tema i
            JOIN temas.tema o ON o.id = i.tema_id
            WHERE o.etiqueta = t.etiqueta AND i.version = p_version AND i.url IS NOT NULL
            ORDER BY i.buscada_en DESC LIMIT 1)
    FROM temas.temas_actuales() t
    WHERE NOT EXISTS (SELECT 1 FROM temas.imagen_tema i WHERE i.tema_id = t.tema_id AND i.version = p_version);
$$;

--
-- Name: FUNCTION temas_sin_imagen(p_version text); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.temas_sin_imagen(p_version text) IS 'Temas del día que todavía no tienen imagen buscada';

--
-- Name: texto_para_verificar(uuid); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.texto_para_verificar(p_declaracion_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT texto_citado FROM temas.declaracion_reportada WHERE id = p_declaracion_id;
$$;

--
-- Name: FUNCTION texto_para_verificar(p_declaracion_id uuid); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.texto_para_verificar(p_declaracion_id uuid) IS 'Texto de una declaración reportada con su fecha, para el servicio de verificación';

--
-- Name: cifras_en_texto(text); Type: FUNCTION; Schema: util; Owner: -
--

CREATE FUNCTION util.cifras_en_texto(p_texto text) RETURNS numeric[]
    LANGUAGE sql IMMUTABLE
    AS $$
    SELECT coalesce(array_agg(valor ORDER BY posicion), '{}')
    FROM (
        SELECT valor, min(posicion) AS posicion
        FROM (
            SELECT replace(replace(m[1], '.', ''), ',', '.')::numeric AS valor, n AS posicion
            FROM regexp_matches(coalesce(p_texto, ''), '(\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+(?:,\d+)?)', 'g')
                 WITH ORDINALITY AS r(m, n)
        ) AS todas
        GROUP BY valor
    ) AS distintas;
$$;

--
-- Name: FUNCTION cifras_en_texto(p_texto text); Type: COMMENT; Schema: util; Owner: -
--

COMMENT ON FUNCTION util.cifras_en_texto(p_texto text) IS 'Cifras de un texto en formato colombiano (1.234,5), en orden de aparición y sin repetir';

--
-- Name: nombre_comparable(text); Type: FUNCTION; Schema: util; Owner: -
--

CREATE FUNCTION util.nombre_comparable(p_nombre text) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    SET search_path TO ''
    AS $$
    SELECT regexp_replace(translate(lower(trim(p_nombre)), 'áéíóúüñ', 'aeiouun'), '\s+', ' ', 'g');
$$;

--
-- Name: FUNCTION nombre_comparable(p_nombre text); Type: COMMENT; Schema: util; Owner: -
--

COMMENT ON FUNCTION util.nombre_comparable(p_nombre text) IS 'Nombre en minúsculas y sin tildes, para comparar nombres de figuras';

--
-- Name: texto_plano(text); Type: FUNCTION; Schema: util; Owner: -
--

CREATE FUNCTION util.texto_plano(p_texto text) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    SET search_path TO ''
    AS $$
    SELECT regexp_replace(
               regexp_replace(
                   regexp_replace(p_texto,
                       '\[([^\]\n]{1,200})\]\((https://[^\s)]+)\)', '\1', 'g'),   -- [texto](https://...)
                   '(^|[^[:alnum:]*])\*\*([^*\s]|[^*\s][^*\n]*[^*\s])\*\*(?![[:alnum:]*])', '\1\2', 'g'),  -- **negrita**
               '(^|[^[:alnum:]*])\*([^*\s]|[^*\s][^*\n]*[^*\s])\*(?![[:alnum:]*])', '\1\2', 'g');          -- *cursiva*
$$;

--
-- Name: FUNCTION texto_plano(p_texto text); Type: COMMENT; Schema: util; Owner: -
--

COMMENT ON FUNCTION util.texto_plano(p_texto text) IS 'Texto sin las marcas de formato: lo que se cuenta, se busca y se verifica';

--
-- Name: afirmaciones_sin_guia(text, integer); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.afirmaciones_sin_guia(p_version text, p_limite integer DEFAULT 20) RETURNS SETOF uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT a.id FROM verificacion.afirmacion a
    WHERE (a.estado IN ('verificada', 'no_verificable', 'requiere_revision'))
      AND a.creado_en > now() - interval '14 days'
      -- Solo textos que alguien puede leer: no se gasta IA en publicaciones retiradas.
      AND (a.publicacion_id IS NULL OR social.texto_para_verificar('publicacion', a.publicacion_id) IS NOT NULL)
      AND NOT EXISTS (SELECT 1 FROM verificacion.guia_redactada g WHERE g.afirmacion_id = a.id AND g.version_prompt = p_version)
    ORDER BY a.creado_en DESC LIMIT p_limite;
$$;

--
-- Name: FUNCTION afirmaciones_sin_guia(p_version text, p_limite integer); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.afirmaciones_sin_guia(p_version text, p_limite integer) IS 'Afirmaciones verificadas que todavía no tienen guía redactada';

--
-- Name: cifras_permitidas(uuid); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.cifras_permitidas(p_verificacion_id uuid) RETURNS numeric[]
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT coalesce(array_agg(DISTINCT n), '{}') FROM (
        SELECT o.valor AS n
        FROM verificacion.evidencia e JOIN oficial.observacion o ON o.id = e.observacion_id
        WHERE e.verificacion_id = p_verificacion_id AND o.valor IS NOT NULL
        UNION ALL
        SELECT round(o.valor, d)
        FROM verificacion.evidencia e JOIN oficial.observacion o ON o.id = e.observacion_id,
             generate_series(0, 2) AS d
        WHERE e.verificacion_id = p_verificacion_id AND o.valor IS NOT NULL
        UNION ALL
        SELECT parte::numeric
        FROM verificacion.evidencia e JOIN oficial.observacion o ON o.id = e.observacion_id,
             LATERAL unnest(string_to_array(o.periodo, '-')) AS parte
        WHERE e.verificacion_id = p_verificacion_id
        UNION ALL
        SELECT a.valor_dicho
        FROM verificacion.verificacion v JOIN verificacion.afirmacion a ON a.id = v.afirmacion_id
        WHERE v.id = p_verificacion_id AND a.valor_dicho IS NOT NULL
        UNION ALL
        SELECT parte::numeric
        FROM verificacion.verificacion v JOIN verificacion.afirmacion a ON a.id = v.afirmacion_id,
             LATERAL unnest(string_to_array(concat_ws('-', a.periodo_desde, a.periodo_hasta), '-')) AS parte
        WHERE v.id = p_verificacion_id AND parte <> ''
    ) AS permitidas;
$$;

--
-- Name: FUNCTION cifras_permitidas(p_verificacion_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.cifras_permitidas(p_verificacion_id uuid) IS 'Cifras que puede usar la explicación de una verificación';

--
-- Name: clave_afirmacion(jsonb); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.clave_afirmacion(f jsonb) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
    SELECT jsonb_build_object(
        'codigo_indicador', f->>'codigo_indicador', 'variante', f->>'variante',
        'periodo_desde', f->>'periodo_desde', 'periodo_hasta', f->>'periodo_hasta',
        'territorio', coalesce(f->>'territorio', 'national'),
        'valor_dicho', trim_scale((f->>'valor_dicho')::numeric),
        'comparacion', coalesce(f->>'comparacion', 'nivel'));
$$;

--
-- Name: FUNCTION clave_afirmacion(f jsonb); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.clave_afirmacion(f jsonb) IS 'Lo que deben compartir dos lecturas de una afirmación para que haya consenso (decisión 33)';

--
-- Name: estado_enlace(uuid); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.estado_enlace(p_enlace_id uuid) RETURNS text
    LANGUAGE sql STABLE
    AS $$
    WITH f AS (
        SELECT fe.id, p.resultado,
               EXISTS (SELECT 1 FROM verificacion.afirmacion a WHERE a.fragmento_enlace_id = fe.id
                       AND a.estado = 'requiere_revision') AS en_revision,
               EXISTS (SELECT 1 FROM verificacion.afirmacion a WHERE a.fragmento_enlace_id = fe.id
                       AND a.estado = 'extraida') AS por_verificar
        FROM verificacion.fragmento_enlace fe
        LEFT JOIN verificacion.procesamiento p ON p.origen_tipo = 'fragmento_enlace' AND p.origen_id = fe.id
        WHERE fe.enlace_id = p_enlace_id)
    SELECT CASE
        WHEN NOT EXISTS (SELECT 1 FROM f) THEN 'sin_cifras'
        WHEN EXISTS (SELECT 1 FROM f WHERE resultado IS NULL OR por_verificar) THEN 'pendiente'
        WHEN EXISTS (SELECT 1 FROM f WHERE resultado = 'fallido' OR en_revision) THEN 'requiere_revision'
        WHEN NOT EXISTS (SELECT 1 FROM f WHERE resultado = 'con_afirmaciones') THEN 'sin_cifras'
        ELSE 'lista' END;
$$;

--
-- Name: FUNCTION estado_enlace(p_enlace_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.estado_enlace(p_enlace_id uuid) IS 'pendiente, requiere_revision, sin_cifras o lista, a partir de sus fragmentos';

--
-- Name: estado_publicacion(uuid); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.estado_publicacion(p_publicacion_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    SELECT CASE
        WHEN p.resultado IS NULL THEN 'pendiente'
        WHEN p.resultado IN ('sin_cifras', 'sin_afirmaciones') THEN 'sin_cifras'
        WHEN p.resultado = 'fallido' THEN 'requiere_revision'
        WHEN EXISTS (SELECT 1 FROM verificacion.afirmacion a
                     WHERE a.publicacion_id = p_publicacion_id AND a.estado = 'requiere_revision') THEN 'requiere_revision'
        WHEN EXISTS (SELECT 1 FROM verificacion.afirmacion a
                     WHERE a.publicacion_id = p_publicacion_id AND a.estado = 'extraida') THEN 'pendiente'
        ELSE 'lista'
    END
    FROM (SELECT (SELECT resultado FROM verificacion.procesamiento
                  WHERE origen_tipo = 'publicacion' AND origen_id = p_publicacion_id) AS resultado) AS p;
$$;

--
-- Name: FUNCTION estado_publicacion(p_publicacion_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.estado_publicacion(p_publicacion_id uuid) IS 'sin_cifras (es opinión), pendiente, lista o requiere_revision';

--
-- Name: eventos_pendientes(text, text[], integer); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer DEFAULT 100) RETURNS SETOF verificacion.evento_salida
    LANGUAGE sql STABLE
    AS $$
    SELECT e.* FROM verificacion.evento_salida e
    WHERE e.tipo_evento = ANY (p_tipos)
      AND NOT EXISTS (SELECT 1 FROM verificacion.entrega_evento d WHERE d.evento_id = e.id AND d.consumidor = p_consumidor)
    ORDER BY e.id
    LIMIT p_limite;
$$;

--
-- Name: FUNCTION eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) IS 'Eventos del outbox de verificación que un consumidor todavía no procesó, en orden';

--
-- Name: fragmento_verificable(text); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.fragmento_verificable(p_texto text) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
    SELECT verificacion.requiere_extraccion(p_texto)
       AND EXISTS (SELECT 1 FROM unnest(util.cifras_en_texto(p_texto)) AS c
                   WHERE NOT (c = trunc(c) AND c BETWEEN 1900 AND 2100));
$$;

--
-- Name: FUNCTION fragmento_verificable(p_texto text); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.fragmento_verificable(p_texto text) IS 'Filtro previo de enlaces: cifra + palabra de los 8 indicadores, y al menos una cifra que no sea un año';

--
-- Name: guia_de(uuid); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.guia_de(p_afirmacion_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    WITH a AS (SELECT * FROM verificacion.afirmacion WHERE id = p_afirmacion_id),
    v AS (SELECT * FROM verificacion.verificacion WHERE afirmacion_id = p_afirmacion_id ORDER BY version DESC LIMIT 1),
    claves AS (
        SELECT 'estado' AS origen, 'en_revision' AS referencia, 0 AS orden FROM a WHERE a.estado = 'requiere_revision'
        UNION ALL SELECT 'motivo', v.motivo_sin_dato, 1 FROM v WHERE v.motivo_sin_dato IS NOT NULL
        UNION ALL SELECT 'conclusion', v.conclusion, 2 FROM v WHERE v.conclusion IN ('se_invierte', 'se_sostiene')
        UNION ALL SELECT 'prueba', r.codigo_prueba, 3 FROM v
                  JOIN verificacion.resultado_prueba r ON r.verificacion_id = v.id WHERE r.resultado = 'con_brecha'
        UNION ALL SELECT 'general', 'antes_de_compartir', 9)
    SELECT jsonb_build_object(
        'motivo', (SELECT m.descripcion FROM v JOIN verificacion.motivo_sin_dato m ON m.codigo = v.motivo_sin_dato),
        'consejos', coalesce((
            SELECT jsonb_agg(jsonb_build_object('origen', c.origen, 'codigo', c.referencia,
                                                'para_entenderlo', c.para_entenderlo, 'pasos', to_jsonb(c.pasos))
                             ORDER BY k.orden, c.referencia)
            FROM claves k JOIN verificacion.consejo c ON c.origen = k.origen AND c.referencia = k.referencia), '[]'),
        'fuentes', coalesce((
            SELECT jsonb_agg(jsonb_build_object('nombre', f.nombre, 'url', f.url, 'como_leer', f.como_leer) ORDER BY f.orden)
            FROM a JOIN oficial.consulta_fuente f ON f.codigo_indicador = a.codigo_indicador), '[]'),
        'redaccion', (SELECT g.texto FROM verificacion.guia_redactada g
                      JOIN verificacion.prompt_vigente p ON p.tipo = 'redactar_guia' AND p.version = g.version_prompt
                      WHERE g.afirmacion_id = p_afirmacion_id AND g.neutral ORDER BY g.creada_en DESC LIMIT 1),
        'otros_medios', coalesce((
            SELECT jsonb_agg(jsonb_build_object('medio', e.medio, 'titulo', e.titulo, 'url', e.url,
                                                'publicada_en', e.publicada_en) ORDER BY e.posicion)
            FROM verificacion.verificacion_externa e WHERE e.afirmacion_id = p_afirmacion_id), '[]'));
$$;

--
-- Name: FUNCTION guia_de(p_afirmacion_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.guia_de(p_afirmacion_id uuid) IS 'Decisión 34: por qué (motivo y consejos), cómo comprobarlo (pasos y fuentes oficiales), la redacción neutral y verificaciones de otros medios';

--
-- Name: lecturas_coinciden(jsonb, jsonb); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.lecturas_coinciden(p_a jsonb, p_b jsonb) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    AS $$
    SELECT verificacion.normalizar_lectura(p_a) = verificacion.normalizar_lectura(p_b);
$$;

--
-- Name: FUNCTION lecturas_coinciden(p_a jsonb, p_b jsonb); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.lecturas_coinciden(p_a jsonb, p_b jsonb) IS 'Verdadero si dos lecturas dicen lo mismo: indicador, variante, periodo, territorio y valor';

--
-- Name: PROCEDURE marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) IS 'un consumidor marca eventos del outbox de verificación como procesados';

--
-- Name: normalizar_lectura(jsonb); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.normalizar_lectura(p_lectura jsonb) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    AS $$
    SELECT coalesce(jsonb_agg(f ORDER BY f::text), '[]'::jsonb)
    FROM (
        SELECT jsonb_build_object(
            'codigo_indicador', x->>'codigo_indicador',
            'variante', x->>'variante',
            'periodo_desde', x->>'periodo_desde',
            'periodo_hasta', x->>'periodo_hasta',
            'territorio', x->>'territorio',
            'valor_dicho', trim_scale((x->>'valor_dicho')::numeric),
            'direccion', x->>'direccion') AS f
        FROM jsonb_array_elements(coalesce(p_lectura, '[]'::jsonb)) AS x
    ) AS afirmaciones;
$$;

--
-- Name: FUNCTION normalizar_lectura(p_lectura jsonb); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.normalizar_lectura(p_lectura jsonb) IS 'Lectura de la IA en forma comparable (orden fijo, cifras sin ceros sobrantes)';

--
-- Name: PROCEDURE registrar_afirmaciones(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_afirmaciones(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer) IS 'Guarda las afirmaciones extraídas de un texto y marca el texto como procesado';

--
-- Name: PROCEDURE registrar_afirmaciones_consenso(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_afirmaciones_consenso(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text) IS 'Decisión 33: consenso por afirmación; lo que coincide sigue al motor, lo demás va a revisión humana. Orígenes: publicación, declaración, declaración reportada y fragmento de enlace';

--
-- Name: PROCEDURE registrar_consulta_externa(IN p_afirmacion_id uuid, IN p_resultados jsonb); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_consulta_externa(IN p_afirmacion_id uuid, IN p_resultados jsonb) IS 'guarda las verificaciones de otros medios encontradas para una afirmación (sin su calificación)';

--
-- Name: PROCEDURE registrar_enlace(IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_enlace(IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean) IS 'Decisión 29: guarda metadatos declarados y fragmentos verificables (nunca el cuerpo); límite de 10 por hora; reutiliza análisis idénticos';

--
-- Name: PROCEDURE registrar_procesamiento(IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_procesamiento(IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text) IS 'anota el resultado de pasar un texto por el filtro previo y la extracción';

--
-- Name: PROCEDURE registrar_revision(IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_revision(IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text) IS 'un verificador confirma o corrige una verificación; si la corrige, la afirmación vuelve a requerir revisión';

--
-- Name: PROCEDURE registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid) IS 'Guarda la versión siguiente de la verificación de una afirmación, con evidencia y pruebas';

--
-- Name: PROCEDURE registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid) IS 'Guarda la versión siguiente de la verificación, con evidencia, pruebas y el motivo si no hay dato comparable (0031)';

--
-- Name: requiere_extraccion(text); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.requiere_extraccion(p_texto text) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
    SELECT cardinality(util.cifras_en_texto(p_texto)) > 0
       AND EXISTS (
           SELECT 1 FROM verificacion.palabra_clave k
           WHERE position(translate(k.palabra, 'áéíóúü', 'aeiouu')
                          IN translate(lower(coalesce(p_texto, '')), 'áéíóúü', 'aeiouu')) > 0);
$$;

--
-- Name: FUNCTION requiere_extraccion(p_texto text); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.requiere_extraccion(p_texto text) IS 'Filtro previo sin IA: verdadero si el texto tiene una cifra y una palabra de los 8 indicadores';

--
-- Name: resumen_conclusiones(uuid[], uuid[], uuid[]); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]) RETURNS TABLE(conclusion text, total bigint, series text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    WITH vigentes AS (
        SELECT DISTINCT ON (a.id) v.conclusion, v.codigo_serie
        FROM verificacion.afirmacion a
        JOIN verificacion.verificacion v ON v.afirmacion_id = a.id
        WHERE a.publicacion_id = ANY (coalesce(p_publicaciones, '{}'))
           OR a.declaracion_id = ANY (coalesce(p_declaraciones, '{}'))
           OR a.declaracion_reportada_id = ANY (coalesce(p_reportadas, '{}'))
        ORDER BY a.id, v.version DESC
    )
    SELECT conclusion, count(*), array_remove(array_agg(DISTINCT codigo_serie), NULL)
    FROM vigentes GROUP BY conclusion ORDER BY conclusion;
$$;

--
-- Name: FUNCTION resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]) IS 'Conteo de conclusiones vigentes y series citadas de un conjunto de textos';

--
-- Name: texto_fragmento(uuid); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.texto_fragmento(p_id uuid) RETURNS text
    LANGUAGE sql STABLE
    AS $$
    SELECT texto FROM verificacion.fragmento_enlace WHERE id = p_id;
$$;

--
-- Name: FUNCTION texto_fragmento(p_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.texto_fragmento(p_id uuid) IS 'Texto de un fragmento de enlace con su fecha de referencia, para verificarlo';

--
-- Name: verificacion_vigente(uuid); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.verificacion_vigente(p_afirmacion_id uuid) RETURNS SETOF verificacion.verificacion
    LANGUAGE sql STABLE
    AS $$
    SELECT * FROM verificacion.verificacion WHERE afirmacion_id = p_afirmacion_id ORDER BY version DESC LIMIT 1;
$$;

--
-- Name: FUNCTION verificacion_vigente(p_afirmacion_id uuid); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.verificacion_vigente(p_afirmacion_id uuid) IS 'La versión vigente (la mayor) de la verificación de una afirmación';
