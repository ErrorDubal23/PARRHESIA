-- 05_triggers.sql · Funciones de trigger y triggers
-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py (2026-11-30).
-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'
-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.

--
-- Name: avisar_trabajo(); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.avisar_trabajo() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM pg_notify('trabajo_ia', 'nuevo');
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION avisar_trabajo(); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.avisar_trabajo() IS 'Trigger: avisa con pg_notify que hay trabajos nuevos en la cola';

--
-- Name: calcular_huella(); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.calcular_huella() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.huella_entrada := encode(sha256(convert_to(NEW.entrada::text, 'UTF8')), 'hex');
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION calcular_huella(); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.calcular_huella() IS 'Trigger: calcula la huella SHA-256 de la entrada de un trabajo de IA, para no repetir trabajos iguales';

--
-- Name: trabajo_cambios_permitidos(); Type: FUNCTION; Schema: ia; Owner: -
--

CREATE FUNCTION ia.trabajo_cambios_permitidos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (NEW.id, NEW.tipo, NEW.version_prompt, NEW.entrada, NEW.huella_entrada, NEW.proveedor, NEW.creado_en)
       IS DISTINCT FROM (OLD.id, OLD.tipo, OLD.version_prompt, OLD.entrada, OLD.huella_entrada, OLD.proveedor, OLD.creado_en) THEN
        RAISE EXCEPTION 'ia.trabajo: el tipo, la versión del prompt, la entrada y el proveedor no cambian';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION trabajo_cambios_permitidos(); Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON FUNCTION ia.trabajo_cambios_permitidos() IS 'Trigger: de un trabajo de IA solo cambian estado, salida, proveedor y fechas; la entrada queda fija';

--
-- Name: alerta_cambio_con_evento(); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.alerta_cambio_con_evento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM oficial.evento_alerta e
        WHERE e.alerta_id = NEW.id
          AND e.evento = CASE NEW.estado WHEN 'cerrada' THEN 'cerrada' ELSE 'reabierta' END
          AND e.creado_en = now()
    ) THEN
        RAISE EXCEPTION 'oficial.alerta: el cambio a % no tiene su evento en evento_alerta', NEW.estado;
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION alerta_cambio_con_evento(); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.alerta_cambio_con_evento() IS 'Trigger diferido: cada cambio de estado de una alerta debe dejar su evento en evento_alerta en la misma transacción';

--
-- Name: alerta_solo_cambia_estado(); Type: FUNCTION; Schema: oficial; Owner: -
--

CREATE FUNCTION oficial.alerta_solo_cambia_estado() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (NEW.serie_id, NEW.observacion_id, NEW.periodo, NEW.territorio, NEW.tipo, NEW.valor, NEW.creado_en)
       IS DISTINCT FROM (OLD.serie_id, OLD.observacion_id, OLD.periodo, OLD.territorio, OLD.tipo, OLD.valor, OLD.creado_en) THEN
        RAISE EXCEPTION 'oficial.alerta: solo puede cambiar el estado';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION alerta_solo_cambia_estado(); Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON FUNCTION oficial.alerta_solo_cambia_estado() IS 'Trigger: en una alerta solo puede cambiar el estado; el resto queda fijo';

--
-- Name: avisar_evento(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.avisar_evento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM pg_notify('evento_salida', 'social');
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION avisar_evento(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.avisar_evento() IS 'Trigger: avisa con pg_notify que hay eventos nuevos en el outbox, para que el grafo no tenga que preguntar';

--
-- Name: comunidad_de_publicacion_fija(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.comunidad_de_publicacion_fija() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF NEW.comunidad_id IS DISTINCT FROM OLD.comunidad_id THEN
        RAISE EXCEPTION 'social.publicacion: la comunidad de una publicación no cambia';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION comunidad_de_publicacion_fija(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.comunidad_de_publicacion_fija() IS 'Trigger: una publicación no cambia de comunidad';

--
-- Name: conservar_administrador(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.conservar_administrador() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF OLD.papel = 'administrador' AND (TG_OP = 'DELETE' OR NEW.papel <> 'administrador') THEN
        PERFORM 1 FROM social.comunidad WHERE id = OLD.comunidad_id FOR UPDATE;
        IF NOT EXISTS (SELECT 1 FROM social.integrante
                       WHERE comunidad_id = OLD.comunidad_id AND papel = 'administrador' AND usuario_id <> OLD.usuario_id) THEN
            RAISE EXCEPTION 'ultimo_administrador: la comunidad debe conservar al menos un administrador';
        END IF;
    END IF;
    RETURN coalesce(NEW, OLD);
END;
$$;

--
-- Name: FUNCTION conservar_administrador(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.conservar_administrador() IS 'Trigger: una comunidad nunca se queda sin administrador';

--
-- Name: conservar_un_admin(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.conservar_un_admin() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM antes WHERE rol = 'admin' AND estado = 'activo')
       AND NOT EXISTS (SELECT 1 FROM social.usuario WHERE rol = 'admin' AND estado = 'activo') THEN
        RAISE EXCEPTION 'ultimo_admin: Parrhesia debe conservar al menos un administrador';
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION conservar_un_admin(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.conservar_un_admin() IS 'Impide quitar o desactivar al último administrador activo';

--
-- Name: contar_integrantes(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.contar_integrantes() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    UPDATE social.comunidad SET total_integrantes = total_integrantes + CASE TG_OP WHEN 'INSERT' THEN 1 ELSE -1 END
    WHERE id = coalesce(NEW.comunidad_id, OLD.comunidad_id);
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION contar_integrantes(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.contar_integrantes() IS 'Trigger: mantiene total_integrantes de la comunidad';

--
-- Name: declaracion_cambios_permitidos(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.declaracion_cambios_permitidos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (NEW.id, NEW.figura_id, NEW.texto, NEW.dicha_el, NEW.tipo, NEW.url_fuente, NEW.registrada_por, NEW.creado_en)
       IS DISTINCT FROM (OLD.id, OLD.figura_id, OLD.texto, OLD.dicha_el, OLD.tipo, OLD.url_fuente, OLD.registrada_por, OLD.creado_en) THEN
        RAISE EXCEPTION 'social.declaracion: solo puede cambiar el estado de la promesa';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION declaracion_cambios_permitidos(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.declaracion_cambios_permitidos() IS 'Trigger: de una declaración solo cambia el estado de la promesa';

--
-- Name: desactivada_es_final(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.desactivada_es_final() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF OLD.estado = 'desactivada' AND NEW.estado <> 'desactivada' AND current_setting('parrhesia.admin', true) IS DISTINCT FROM 'si' THEN
        RAISE EXCEPTION 'cuenta_desactivada: una cuenta desactivada no se reactiva desde la aplicación';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION desactivada_es_final(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.desactivada_es_final() IS 'Trigger: una cuenta desactivada no vuelve a activarse';

--
-- Name: emitir_evento(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.emitir_evento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_tipo_entidad text;
    v_entidad      text;
    v_evento       text;
    v_datos        jsonb;
BEGIN
    CASE TG_TABLE_NAME
    WHEN 'usuario' THEN
        IF TG_OP = 'UPDATE' AND OLD.estado IS NOT DISTINCT FROM NEW.estado THEN
            RETURN NULL;
        END IF;
        v_tipo_entidad := 'usuario'; v_entidad := NEW.id::text;
        v_evento := CASE TG_OP WHEN 'INSERT' THEN 'usuario_creado' ELSE 'usuario_cambio_estado' END;
        v_datos := jsonb_build_object('id', NEW.id, 'nombre_usuario', NEW.nombre_usuario,
                                      'estado', NEW.estado, 'creado_en', NEW.creado_en);
    WHEN 'seguimiento' THEN
        v_tipo_entidad := 'seguimiento';
        IF TG_OP = 'INSERT' THEN
            v_evento := 'seguimiento_creado';
            v_entidad := NEW.seguidor_id || ':' || NEW.seguido_id;
            v_datos := jsonb_build_object('seguidor', NEW.seguidor_id, 'seguido', NEW.seguido_id, 'en', NEW.creado_en);
        ELSE
            v_evento := 'seguimiento_borrado';
            v_entidad := OLD.seguidor_id || ':' || OLD.seguido_id;
            v_datos := jsonb_build_object('seguidor', OLD.seguidor_id, 'seguido', OLD.seguido_id, 'en', now());
        END IF;
    WHEN 'publicacion' THEN
        IF TG_OP = 'UPDATE' AND OLD.estado IS NOT DISTINCT FROM NEW.estado THEN
            RETURN NULL;
        END IF;
        v_tipo_entidad := 'publicacion'; v_entidad := NEW.id::text;
        IF TG_OP = 'INSERT' THEN
            v_evento := 'publicacion_creada';
            v_datos := jsonb_build_object('id', NEW.id, 'autor', NEW.autor_id, 'responde_a', NEW.responde_a_id,
                                          'comparte', NEW.comparte_id, 'creado_en', NEW.creado_en);
        ELSE
            v_evento := 'publicacion_retirada';
            v_datos := jsonb_build_object('id', NEW.id, 'estado', NEW.estado);
        END IF;
    WHEN 'publicacion_etiqueta' THEN
        v_tipo_entidad := 'publicacion'; v_entidad := NEW.publicacion_id::text; v_evento := 'publicacion_etiquetada';
        v_datos := jsonb_build_object('publicacion', NEW.publicacion_id,
                                      'etiqueta', (SELECT nombre FROM social.etiqueta WHERE id = NEW.etiqueta_id));
    WHEN 'mencion_usuario' THEN
        v_tipo_entidad := 'publicacion'; v_entidad := NEW.publicacion_id::text; v_evento := 'publicacion_menciona';
        v_datos := jsonb_build_object('publicacion', NEW.publicacion_id, 'tipo_destino', 'usuario',
                                      'destino_id', NEW.usuario_id);
    WHEN 'mencion_figura' THEN
        v_tipo_entidad := 'publicacion'; v_entidad := NEW.publicacion_id::text; v_evento := 'publicacion_menciona';
        v_datos := jsonb_build_object('publicacion', NEW.publicacion_id, 'tipo_destino', 'figura',
                                      'destino_id', NEW.figura_id);
    WHEN 'reaccion' THEN
        v_tipo_entidad := 'reaccion';
        IF TG_OP = 'DELETE' THEN
            v_entidad := OLD.publicacion_id || ':' || OLD.usuario_id; v_evento := 'reaccion_quitada';
            v_datos := jsonb_build_object('publicacion', OLD.publicacion_id, 'usuario', OLD.usuario_id, 'en', now());
        ELSE
            v_entidad := NEW.publicacion_id || ':' || NEW.usuario_id; v_evento := 'reaccion_puesta';
            v_datos := jsonb_build_object('publicacion', NEW.publicacion_id, 'usuario', NEW.usuario_id,
                                          'tipo', NEW.tipo, 'en', now());
        END IF;
    WHEN 'figura_publica' THEN
        v_tipo_entidad := 'figura'; v_entidad := NEW.id::text; v_evento := 'figura_creada';
        v_datos := jsonb_build_object('id', NEW.id, 'nombre_completo', NEW.nombre_completo);
    WHEN 'declaracion' THEN
        v_tipo_entidad := 'declaracion'; v_entidad := NEW.id::text; v_evento := 'declaracion_creada';
        v_datos := jsonb_build_object('id', NEW.id, 'figura', NEW.figura_id, 'dicha_el', NEW.dicha_el);
    END CASE;

    INSERT INTO social.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
    VALUES (v_tipo_entidad, v_entidad, v_evento, v_datos);
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION emitir_evento(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.emitir_evento() IS 'Escribe en el outbox el evento de cada cambio de la red, en la misma transacción';

--
-- Name: emitir_evento_comunidad(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.emitir_evento_comunidad() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF TG_TABLE_NAME = 'publicacion' THEN
        INSERT INTO social.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
        VALUES ('publicacion', NEW.id::text, 'publicacion_en_comunidad',
                jsonb_build_object('publicacion', NEW.id, 'comunidad', NEW.comunidad_id));
    ELSIF TG_TABLE_NAME = 'comunidad' THEN
        INSERT INTO social.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
        VALUES ('comunidad', NEW.id::text, CASE TG_OP WHEN 'INSERT' THEN 'comunidad_creada' ELSE 'comunidad_actualizada' END,
                jsonb_build_object('id', NEW.id, 'nombre', NEW.nombre, 'privacidad', NEW.privacidad, 'creada_en', NEW.creada_en));
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO social.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
        VALUES ('integrante', NEW.comunidad_id || ':' || NEW.usuario_id, 'integrante_agregado',
                jsonb_build_object('comunidad', NEW.comunidad_id, 'usuario', NEW.usuario_id, 'desde', NEW.desde));
    ELSE
        INSERT INTO social.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
        VALUES ('integrante', OLD.comunidad_id || ':' || OLD.usuario_id, 'integrante_quitado',
                jsonb_build_object('comunidad', OLD.comunidad_id, 'usuario', OLD.usuario_id));
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION emitir_evento_comunidad(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.emitir_evento_comunidad() IS 'Trigger: deja en el outbox los cambios de comunidades e integrantes, para el grafo';

--
-- Name: emitir_perfil_actualizado(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.emitir_perfil_actualizado() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    INSERT INTO social.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
    VALUES ('usuario', NEW.id::text, 'usuario_actualizado',
            jsonb_build_object('id', NEW.id, 'nombre_usuario', NEW.nombre_usuario));
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION emitir_perfil_actualizado(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.emitir_perfil_actualizado() IS 'Evento usuario_actualizado cuando cambia el nombre de usuario';

--
-- Name: publicacion_cambios_permitidos(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.publicacion_cambios_permitidos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (NEW.id, NEW.autor_id, NEW.texto, NEW.responde_a_id, NEW.comparte_id, NEW.creado_en)
       IS DISTINCT FROM (OLD.id, OLD.autor_id, OLD.texto, OLD.responde_a_id, OLD.comparte_id, OLD.creado_en) THEN
        RAISE EXCEPTION 'social.publicacion: una publicación no se edita; solo se puede retirar';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION publicacion_cambios_permitidos(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.publicacion_cambios_permitidos() IS 'Trigger: de una publicación solo cambian su estado (retirar), sus contadores y si está fijada; el texto no se edita';

--
-- Name: publicacion_contadores(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.publicacion_contadores() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    delta int := CASE WHEN TG_OP = 'INSERT' THEN 1 ELSE -1 END;
BEGIN
    IF TG_OP = 'UPDATE' AND NOT (OLD.estado = 'visible' AND NEW.estado <> 'visible') THEN
        RETURN NULL;
    END IF;
    IF NEW.responde_a_id IS NOT NULL THEN
        UPDATE social.publicacion SET total_respuestas = total_respuestas + delta WHERE id = NEW.responde_a_id;
    ELSIF NEW.comparte_id IS NOT NULL THEN
        UPDATE social.publicacion SET total_compartidas = total_compartidas + delta WHERE id = NEW.comparte_id;
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION publicacion_contadores(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.publicacion_contadores() IS 'Trigger: mantiene total_respuestas y total_compartidas de la publicación original';

--
-- Name: publicacion_en_comunidad(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.publicacion_en_comunidad() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    v_original uuid;
BEGIN
    IF NEW.responde_a_id IS NOT NULL THEN
        SELECT comunidad_id INTO NEW.comunidad_id FROM social.publicacion WHERE id = NEW.responde_a_id;
    ELSE
        NEW.comunidad_id := nullif(current_setting('parrhesia.comunidad', true), '')::uuid;
    END IF;
    IF NEW.comunidad_id IS NOT NULL AND NOT coalesce(social.puede(NEW.comunidad_id, NEW.autor_id, 'publicar'), false) THEN
        RAISE EXCEPTION 'no_integrante: solo los integrantes publican en una comunidad';
    END IF;
    IF NEW.comparte_id IS NOT NULL THEN
        SELECT comunidad_id INTO v_original FROM social.publicacion WHERE id = NEW.comparte_id;
        IF v_original IS NOT NULL AND (SELECT privacidad FROM social.comunidad WHERE id = v_original) = 'privada' THEN
            RAISE EXCEPTION 'publicacion_privada: lo publicado en una comunidad privada no se comparte fuera de ella';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION publicacion_en_comunidad(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.publicacion_en_comunidad() IS 'Trigger: solo los integrantes publican o responden dentro de una comunidad';

--
-- Name: reaccion_contadores(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.reaccion_contadores() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE social.publicacion SET total_reacciones = total_reacciones + 1 WHERE id = NEW.publicacion_id;
    ELSE
        UPDATE social.publicacion SET total_reacciones = total_reacciones - 1 WHERE id = OLD.publicacion_id;
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION reaccion_contadores(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.reaccion_contadores() IS 'Trigger: mantiene total_reacciones de la publicación';

--
-- Name: rol_solo_por_procedimiento(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.rol_solo_por_procedimiento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Solo dentro de los procedimientos (que marcan la transacción) y nunca con el rol de un servicio: un servicio
    -- que pusiera la marca por su cuenta igual quedaría por fuera, porque el procedimiento corre como dueño.
    IF NEW.rol IS DISTINCT FROM OLD.rol
       AND (coalesce(current_setting('parrhesia.cambio_rol', true), '') <> 'procedimiento' OR current_user LIKE 'svc\_%') THEN
        RAISE EXCEPTION 'rol_por_procedimiento: el rol solo cambia con social.asignar_rol (queda en la bitácora)';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION rol_solo_por_procedimiento(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.rol_solo_por_procedimiento() IS 'Trigger: el rol de una cuenta solo cambia con asignar_rol, que deja bitácora';

--
-- Name: sesion_solo_se_revoca(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.sesion_solo_se_revoca() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.revocada_en IS NOT NULL OR NEW.revocada_en IS NULL
       OR (to_jsonb(NEW) - 'revocada_en') IS DISTINCT FROM (to_jsonb(OLD) - 'revocada_en') THEN
        RAISE EXCEPTION 'social.sesion: una sesión solo se puede revocar, una vez';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION sesion_solo_se_revoca(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.sesion_solo_se_revoca() IS 'Trigger: de una sesión solo se puede llenar revocada_en, una vez';

--
-- Name: usuario_normalizar(); Type: FUNCTION; Schema: social; Owner: -
--

CREATE FUNCTION social.usuario_normalizar() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    NEW.correo := lower(trim(NEW.correo));
    NEW.nombre_usuario := lower(trim(NEW.nombre_usuario));
    IF TG_OP = 'UPDATE' AND (NEW.id, NEW.creado_en) IS DISTINCT FROM (OLD.id, OLD.creado_en) THEN
        RAISE EXCEPTION 'social.usuario: el id y la fecha de creación no cambian';
    END IF;
    IF TG_OP = 'INSERT' OR NEW.nombre_usuario IS DISTINCT FROM OLD.nombre_usuario THEN
        -- Un nombre reservado solo lo puede volver a tomar su dueño.
        IF EXISTS (SELECT 1 FROM social.nombre_anterior a WHERE a.nombre = NEW.nombre_usuario AND a.usuario_id <> NEW.id) THEN
            RAISE EXCEPTION 'nombre_reservado: ese nombre de usuario perteneció a otra cuenta';
        END IF;
    END IF;
    IF TG_OP = 'UPDATE' AND NEW.nombre_usuario IS DISTINCT FROM OLD.nombre_usuario THEN
        IF EXISTS (SELECT 1 FROM social.nombre_anterior a
                   WHERE a.usuario_id = NEW.id AND a.usado_hasta > now() - interval '30 days') THEN
            RAISE EXCEPTION 'cambio_nombre_reciente: el nombre de usuario se puede cambiar una vez cada 30 días';
        END IF;
        INSERT INTO social.nombre_anterior (nombre, usuario_id, usado_hasta) VALUES (OLD.nombre_usuario, NEW.id, now())
        ON CONFLICT (nombre) DO UPDATE SET usado_hasta = EXCLUDED.usado_hasta;
        DELETE FROM social.nombre_anterior WHERE nombre = NEW.nombre_usuario AND usuario_id = NEW.id;  -- vuelve a ser el actual
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION usuario_normalizar(); Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON FUNCTION social.usuario_normalizar() IS 'Trigger: guarda correo y nombre de usuario en minúsculas y sin espacios, para que sean únicos de verdad';

--
-- Name: avisar_evento(); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.avisar_evento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM pg_notify('evento_salida', 'temas');
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION avisar_evento(); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.avisar_evento() IS 'Trigger: avisa con pg_notify que hay eventos nuevos en el outbox de temas';

--
-- Name: calcular_huella(); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.calcular_huella() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.huella := encode(sha256(convert_to(
        concat_ws(E'\n', NEW.titulo, NEW.resumen, NEW.texto), 'UTF8')), 'hex');
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION calcular_huella(); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.calcular_huella() IS 'Trigger: calcula la huella de un artículo para no guardarlo dos veces';

--
-- Name: emitir_declaracion(); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.emitir_declaracion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO temas.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
    VALUES ('declaracion_reportada', NEW.id::text, 'declaracion_reportada_creada',
            jsonb_build_object('id', NEW.id, 'articulo', NEW.articulo_id, 'actor', NEW.actor, 'figura', NEW.figura_id));
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION emitir_declaracion(); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.emitir_declaracion() IS 'Trigger: deja en el outbox de temas cada declaración reportada nueva, para que la verifique el motor';

--
-- Name: validar_declaracion(); Type: FUNCTION; Schema: temas; Owner: -
--

CREATE FUNCTION temas.validar_declaracion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    a temas.articulo;
BEGIN
    SELECT * INTO a FROM temas.articulo WHERE id = NEW.articulo_id;
    IF position(NEW.texto_citado IN a.titulo) = 0
       AND position(NEW.texto_citado IN coalesce(a.resumen, '')) = 0
       AND position(NEW.texto_citado IN coalesce(a.texto, '')) = 0 THEN
        RAISE EXCEPTION 'cita_no_textual: la cita no aparece tal cual en el artículo %', NEW.articulo_id;
    END IF;
    IF NEW.figura_id IS NOT NULL AND NOT social.figura_existe(NEW.figura_id) THEN
        RAISE EXCEPTION 'figura_inexistente: la figura % no existe', NEW.figura_id;
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION validar_declaracion(); Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON FUNCTION temas.validar_declaracion() IS 'Trigger: la cita de una declaración reportada debe aparecer textual en el artículo';

--
-- Name: marcar_actualizado(); Type: FUNCTION; Schema: util; Owner: -
--

CREATE FUNCTION util.marcar_actualizado() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.actualizado_en := now();
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION marcar_actualizado(); Type: COMMENT; Schema: util; Owner: -
--

COMMENT ON FUNCTION util.marcar_actualizado() IS 'Trigger que pone actualizado_en = now() en cada UPDATE';

--
-- Name: prohibir_cambios(); Type: FUNCTION; Schema: util; Owner: -
--

CREATE FUNCTION util.prohibir_cambios() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION '%.% es de solo inserción: no se permite %', TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP;
END;
$$;

--
-- Name: FUNCTION prohibir_cambios(); Type: COMMENT; Schema: util; Owner: -
--

COMMENT ON FUNCTION util.prohibir_cambios() IS 'Trigger de las tablas de solo inserción (historial y evidencia)';

--
-- Name: validar_transicion(); Type: FUNCTION; Schema: util; Owner: -
--

CREATE FUNCTION util.validar_transicion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    permitidas jsonb := TG_ARGV[0]::jsonb;
    anterior   text  := to_jsonb(OLD) ->> 'estado';
    nuevo      text  := to_jsonb(NEW) ->> 'estado';
BEGIN
    IF anterior IS DISTINCT FROM nuevo AND NOT coalesce((permitidas -> anterior) ? nuevo, false) THEN
        RAISE EXCEPTION '%.%: no se permite pasar de % a %', TG_TABLE_SCHEMA, TG_TABLE_NAME, anterior, nuevo;
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION validar_transicion(); Type: COMMENT; Schema: util; Owner: -
--

COMMENT ON FUNCTION util.validar_transicion() IS 'Trigger genérico de máquina de estados: solo permite las transiciones que recibe como argumento';

--
-- Name: afirmacion_cambios_permitidos(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.afirmacion_cambios_permitidos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (to_jsonb(NEW) - 'estado') IS DISTINCT FROM (to_jsonb(OLD) - 'estado') THEN
        RAISE EXCEPTION 'verificacion.afirmacion: solo puede cambiar el estado';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION afirmacion_cambios_permitidos(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.afirmacion_cambios_permitidos() IS 'Trigger: de una afirmación solo cambia su estado; lo que dijo el texto queda fijo';

--
-- Name: afirmacion_destino_existe(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.afirmacion_destino_existe() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (NEW.publicacion_id IS NOT NULL AND NOT social.publicacion_existe(NEW.publicacion_id))
       OR (NEW.declaracion_id IS NOT NULL AND NOT social.declaracion_existe(NEW.declaracion_id))
       OR (NEW.declaracion_reportada_id IS NOT NULL AND NOT temas.declaracion_existe(NEW.declaracion_reportada_id)) THEN
        RAISE EXCEPTION 'origen_inexistente: el texto de la afirmación no existe';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION afirmacion_destino_existe(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.afirmacion_destino_existe() IS 'Trigger: la publicación, declaración o fragmento de donde sale la afirmación debe existir (integridad entre esquemas sin FK)';

--
-- Name: avisar_evento(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.avisar_evento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM pg_notify('evento_salida', 'verificacion');
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION avisar_evento(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.avisar_evento() IS 'Trigger: avisa con pg_notify que hay eventos nuevos en el outbox de verificación';

--
-- Name: emitir_verificacion(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.emitir_verificacion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    a verificacion.afirmacion;
BEGIN
    SELECT * INTO a FROM verificacion.afirmacion WHERE id = NEW.afirmacion_id;
    INSERT INTO verificacion.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
    VALUES ('verificacion', NEW.id::text, 'verificacion_publicada',
            jsonb_build_object('verificacion', NEW.id, 'afirmacion', a.id, 'publicacion', a.publicacion_id,
                               'declaracion', a.declaracion_id, 'declaracion_reportada', a.declaracion_reportada_id,
                               'serie', NEW.codigo_serie, 'indicador', a.codigo_indicador,
                               'conclusion', NEW.conclusion, 'version', NEW.version));
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION emitir_verificacion(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.emitir_verificacion() IS 'Trigger: deja en el outbox cada verificación publicada, para el grafo y la página';

--
-- Name: evidencia_observacion_aceptada(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.evidencia_observacion_aceptada() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT oficial.esta_aceptada(NEW.observacion_id) THEN
        RAISE EXCEPTION 'evidencia_no_aceptada: la observación % no es la versión vigente aceptada', NEW.observacion_id;
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION evidencia_observacion_aceptada(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.evidencia_observacion_aceptada() IS 'Trigger: solo una observación oficial aceptada (no en cuarentena) puede ser evidencia';

--
-- Name: explicacion_cifras_respaldadas(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.explicacion_cifras_respaldadas() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_sobrantes numeric[];
BEGIN
    IF NEW.explicacion_validada THEN
        SELECT array_agg(c) INTO v_sobrantes
        FROM unnest(util.cifras_en_texto(NEW.explicacion)) AS c
        WHERE c <> ALL (verificacion.cifras_permitidas(NEW.id));
        IF v_sobrantes IS NOT NULL THEN
            RAISE EXCEPTION 'cifra_sin_respaldo: la explicación usa % y no está en la evidencia', v_sobrantes;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION explicacion_cifras_respaldadas(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.explicacion_cifras_respaldadas() IS 'Trigger diferido: rechaza la explicación si cita un número que no está en la evidencia ni en lo que dijo el texto';

--
-- Name: refrescar_conclusiones(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.refrescar_conclusiones() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY verificacion.conclusiones_por_indicador;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION refrescar_conclusiones(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.refrescar_conclusiones() IS 'Refresca verificacion.conclusiones_por_indicador (la llama el trigger tras cada verificación nueva)';

--
-- Name: revision_por_verificador(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.revision_por_verificador() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF coalesce(social.rol_usuario(NEW.revisor_id), '') NOT IN ('verificador', 'admin') THEN
        RAISE EXCEPTION 'sin_permiso: solo un verificador o un administrador revisa verificaciones';
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION revision_por_verificador(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.revision_por_verificador() IS 'Trigger: solo una cuenta con rol verificador o admin puede registrar una revisión humana';

--
-- Name: verificacion_serie_existe(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.verificacion_serie_existe() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.codigo_serie IS NOT NULL AND NOT oficial.serie_aprobada(NEW.codigo_serie) THEN
        RAISE EXCEPTION 'serie_no_aprobada: la serie % no existe o no está aprobada', NEW.codigo_serie;
    END IF;
    RETURN NEW;
END;
$$;

--
-- Name: FUNCTION verificacion_serie_existe(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.verificacion_serie_existe() IS 'Trigger: la serie citada debe existir en el catálogo oficial y estar aprobada';

--
-- Name: verificacion_tiene_evidencia(); Type: FUNCTION; Schema: verificacion; Owner: -
--

CREATE FUNCTION verificacion.verificacion_tiene_evidencia() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.conclusion <> 'sin_dato_comparable' AND NOT EXISTS (
        SELECT 1 FROM verificacion.evidencia WHERE verificacion_id = NEW.id AND rol = 'citada') THEN
        RAISE EXCEPTION 'sin_evidencia: la conclusión % no tiene una observación oficial citada', NEW.conclusion;
    END IF;
    RETURN NULL;
END;
$$;

--
-- Name: FUNCTION verificacion_tiene_evidencia(); Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON FUNCTION verificacion.verificacion_tiene_evidencia() IS 'Trigger diferido: al confirmar, toda conclusión con dato debe tener evidencia';

--
-- Name: credencial credencial_actualizado; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER credencial_actualizado BEFORE UPDATE ON ia.credencial FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER credencial_actualizado ON credencial; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER credencial_actualizado ON ia.credencial IS 'Pone actualizado_en = now() cada vez que cambia una fila de ia.credencial';

--
-- Name: intento intento_solo_insercion; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER intento_solo_insercion BEFORE DELETE OR UPDATE ON ia.intento FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER intento_solo_insercion ON intento; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER intento_solo_insercion ON ia.intento IS 'Solo inserción: impide modificar o borrar filas en ia.intento, para que el historial no se pueda reescribir';

--
-- Name: trabajo trabajo_aviso; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER trabajo_aviso AFTER INSERT ON ia.trabajo FOR EACH STATEMENT EXECUTE FUNCTION ia.avisar_trabajo();

--
-- Name: TRIGGER trabajo_aviso ON trabajo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER trabajo_aviso ON ia.trabajo IS 'Avisa con pg_notify al trabajador de IA que hay trabajos nuevos';

--
-- Name: trabajo trabajo_cambios_permitidos; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER trabajo_cambios_permitidos BEFORE UPDATE ON ia.trabajo FOR EACH ROW EXECUTE FUNCTION ia.trabajo_cambios_permitidos();

--
-- Name: TRIGGER trabajo_cambios_permitidos ON trabajo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER trabajo_cambios_permitidos ON ia.trabajo IS 'La entrada de un trabajo de IA no cambia; solo su estado y su salida';

--
-- Name: trabajo trabajo_huella; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER trabajo_huella BEFORE INSERT ON ia.trabajo FOR EACH ROW EXECUTE FUNCTION ia.calcular_huella();

--
-- Name: TRIGGER trabajo_huella ON trabajo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER trabajo_huella ON ia.trabajo IS 'Calcula la huella de la entrada para no pagar dos veces el mismo trabajo';

--
-- Name: trabajo trabajo_sin_borrado; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER trabajo_sin_borrado BEFORE DELETE ON ia.trabajo FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER trabajo_sin_borrado ON trabajo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER trabajo_sin_borrado ON ia.trabajo IS 'Solo inserción: impide borrar filas en ia.trabajo, para que el historial no se pueda reescribir';

--
-- Name: trabajo trabajo_transicion; Type: TRIGGER; Schema: ia; Owner: -
--

CREATE TRIGGER trabajo_transicion BEFORE UPDATE OF estado ON ia.trabajo FOR EACH ROW EXECUTE FUNCTION util.validar_transicion('{"en_cola": ["en_curso"], "en_curso": ["en_cola", "terminado", "fallido"]}');

--
-- Name: TRIGGER trabajo_transicion ON trabajo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TRIGGER trabajo_transicion ON ia.trabajo IS 'Máquina de estados: solo deja pasar los cambios de estado válidos en ia.trabajo';

--
-- Name: alerta alerta_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER alerta_actualizado BEFORE UPDATE ON oficial.alerta FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER alerta_actualizado ON alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER alerta_actualizado ON oficial.alerta IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.alerta';

--
-- Name: alerta alerta_cambio_con_evento; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE CONSTRAINT TRIGGER alerta_cambio_con_evento AFTER UPDATE OF estado ON oficial.alerta DEFERRABLE INITIALLY DEFERRED FOR EACH ROW WHEN ((old.estado IS DISTINCT FROM new.estado)) EXECUTE FUNCTION oficial.alerta_cambio_con_evento();

--
-- Name: TRIGGER alerta_cambio_con_evento ON alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER alerta_cambio_con_evento ON oficial.alerta IS 'Diferido: cada cambio de estado de una alerta debe quedar en evento_alerta (auditoría)';

--
-- Name: alerta alerta_sin_borrado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER alerta_sin_borrado BEFORE DELETE ON oficial.alerta FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER alerta_sin_borrado ON alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER alerta_sin_borrado ON oficial.alerta IS 'Solo inserción: impide borrar filas en oficial.alerta, para que el historial no se pueda reescribir';

--
-- Name: alerta alerta_solo_cambia_estado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER alerta_solo_cambia_estado BEFORE UPDATE ON oficial.alerta FOR EACH ROW EXECUTE FUNCTION oficial.alerta_solo_cambia_estado();

--
-- Name: TRIGGER alerta_solo_cambia_estado ON alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER alerta_solo_cambia_estado ON oficial.alerta IS 'En una alerta solo puede cambiar el estado';

--
-- Name: alerta alerta_transicion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER alerta_transicion BEFORE UPDATE OF estado ON oficial.alerta FOR EACH ROW EXECUTE FUNCTION util.validar_transicion('{"abierta": ["cerrada"], "cerrada": ["abierta"]}');

--
-- Name: TRIGGER alerta_transicion ON alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER alerta_transicion ON oficial.alerta IS 'Máquina de estados: solo deja pasar los cambios de estado válidos en oficial.alerta';

--
-- Name: aprobacion_serie aprobacion_serie_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER aprobacion_serie_solo_insercion BEFORE DELETE OR UPDATE ON oficial.aprobacion_serie FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER aprobacion_serie_solo_insercion ON aprobacion_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER aprobacion_serie_solo_insercion ON oficial.aprobacion_serie IS 'Solo inserción: impide modificar o borrar filas en oficial.aprobacion_serie, para que el historial no se pueda reescribir';

--
-- Name: archivo_evidencia archivo_evidencia_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER archivo_evidencia_solo_insercion BEFORE DELETE OR UPDATE ON oficial.archivo_evidencia FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER archivo_evidencia_solo_insercion ON archivo_evidencia; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER archivo_evidencia_solo_insercion ON oficial.archivo_evidencia IS 'Solo inserción: impide modificar o borrar filas en oficial.archivo_evidencia, para que el historial no se pueda reescribir';

--
-- Name: archivo_original archivo_original_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER archivo_original_solo_insercion BEFORE DELETE OR UPDATE ON oficial.archivo_original FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER archivo_original_solo_insercion ON archivo_original; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER archivo_original_solo_insercion ON oficial.archivo_original IS 'Solo inserción: impide modificar o borrar filas en oficial.archivo_original, para que el historial no se pueda reescribir';

--
-- Name: brecha_contexto brecha_contexto_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER brecha_contexto_actualizado BEFORE UPDATE ON oficial.brecha_contexto FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER brecha_contexto_actualizado ON brecha_contexto; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER brecha_contexto_actualizado ON oficial.brecha_contexto IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.brecha_contexto';

--
-- Name: comparacion_contraste comparacion_contraste_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER comparacion_contraste_solo_insercion BEFORE DELETE OR UPDATE ON oficial.comparacion_contraste FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER comparacion_contraste_solo_insercion ON comparacion_contraste; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER comparacion_contraste_solo_insercion ON oficial.comparacion_contraste IS 'Solo inserción: impide modificar o borrar filas en oficial.comparacion_contraste, para que el historial no se pueda reescribir';

--
-- Name: descarga descarga_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER descarga_solo_insercion BEFORE DELETE OR UPDATE ON oficial.descarga FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER descarga_solo_insercion ON descarga; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER descarga_solo_insercion ON oficial.descarga IS 'Solo inserción: impide modificar o borrar filas en oficial.descarga, para que el historial no se pueda reescribir';

--
-- Name: diferencia_version diferencia_version_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER diferencia_version_actualizado BEFORE UPDATE ON oficial.diferencia_version FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER diferencia_version_actualizado ON diferencia_version; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER diferencia_version_actualizado ON oficial.diferencia_version IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.diferencia_version';

--
-- Name: evento_alerta evento_alerta_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER evento_alerta_solo_insercion BEFORE DELETE OR UPDATE ON oficial.evento_alerta FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER evento_alerta_solo_insercion ON evento_alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER evento_alerta_solo_insercion ON oficial.evento_alerta IS 'Solo inserción: impide modificar o borrar filas en oficial.evento_alerta, para que el historial no se pueda reescribir';

--
-- Name: fuente fuente_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER fuente_actualizado BEFORE UPDATE ON oficial.fuente FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER fuente_actualizado ON fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER fuente_actualizado ON oficial.fuente IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.fuente';

--
-- Name: indicador indicador_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER indicador_actualizado BEFORE UPDATE ON oficial.indicador FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER indicador_actualizado ON indicador; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER indicador_actualizado ON oficial.indicador IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.indicador';

--
-- Name: nota_serie nota_serie_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER nota_serie_actualizado BEFORE UPDATE ON oficial.nota_serie FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER nota_serie_actualizado ON nota_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER nota_serie_actualizado ON oficial.nota_serie IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.nota_serie';

--
-- Name: observacion observacion_solo_insercion; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER observacion_solo_insercion BEFORE DELETE OR UPDATE ON oficial.observacion FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER observacion_solo_insercion ON observacion; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER observacion_solo_insercion ON oficial.observacion IS 'Solo inserción: impide modificar o borrar filas en oficial.observacion, para que el historial no se pueda reescribir';

--
-- Name: serie serie_actualizado; Type: TRIGGER; Schema: oficial; Owner: -
--

CREATE TRIGGER serie_actualizado BEFORE UPDATE ON oficial.serie FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER serie_actualizado ON serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TRIGGER serie_actualizado ON oficial.serie IS 'Pone actualizado_en = now() cada vez que cambia una fila de oficial.serie';

--
-- Name: bitacora_comunidad bitacora_comunidad_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER bitacora_comunidad_solo_insercion BEFORE DELETE OR UPDATE ON social.bitacora_comunidad FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER bitacora_comunidad_solo_insercion ON bitacora_comunidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER bitacora_comunidad_solo_insercion ON social.bitacora_comunidad IS 'Solo inserción: impide modificar o borrar filas en social.bitacora_comunidad, para que el historial no se pueda reescribir';

--
-- Name: bitacora_figura bitacora_figura_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER bitacora_figura_solo_insercion BEFORE DELETE OR UPDATE ON social.bitacora_figura FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER bitacora_figura_solo_insercion ON bitacora_figura; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER bitacora_figura_solo_insercion ON social.bitacora_figura IS 'Solo inserción: impide modificar o borrar filas en social.bitacora_figura, para que el historial no se pueda reescribir';

--
-- Name: cambio_rol cambio_rol_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER cambio_rol_solo_insercion BEFORE DELETE OR UPDATE ON social.cambio_rol FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER cambio_rol_solo_insercion ON cambio_rol; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER cambio_rol_solo_insercion ON social.cambio_rol IS 'Solo inserción: impide modificar o borrar filas en social.cambio_rol, para que el historial no se pueda reescribir';

--
-- Name: comunidad comunidad_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER comunidad_salida AFTER INSERT OR UPDATE OF nombre, privacidad ON social.comunidad FOR EACH ROW EXECUTE FUNCTION social.emitir_evento_comunidad();

--
-- Name: TRIGGER comunidad_salida ON comunidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER comunidad_salida ON social.comunidad IS 'Outbox: anota la comunidad creada o cambiada, para Neo4j';

--
-- Name: declaracion declaracion_cambios_permitidos; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER declaracion_cambios_permitidos BEFORE UPDATE ON social.declaracion FOR EACH ROW EXECUTE FUNCTION social.declaracion_cambios_permitidos();

--
-- Name: TRIGGER declaracion_cambios_permitidos ON declaracion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER declaracion_cambios_permitidos ON social.declaracion IS 'De una declaración solo cambia el estado de la promesa';

--
-- Name: declaracion declaracion_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER declaracion_salida AFTER INSERT ON social.declaracion FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER declaracion_salida ON declaracion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER declaracion_salida ON social.declaracion IS 'Outbox: anota el cambio de social.declaracion como evento en la misma transacción, para Neo4j';

--
-- Name: declaracion declaracion_sin_borrado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER declaracion_sin_borrado BEFORE DELETE ON social.declaracion FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER declaracion_sin_borrado ON declaracion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER declaracion_sin_borrado ON social.declaracion IS 'Solo inserción: impide borrar filas en social.declaracion, para que el historial no se pueda reescribir';

--
-- Name: entrega_evento entrega_evento_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER entrega_evento_solo_insercion BEFORE DELETE OR UPDATE ON social.entrega_evento FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER entrega_evento_solo_insercion ON entrega_evento; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER entrega_evento_solo_insercion ON social.entrega_evento IS 'Solo inserción: impide modificar o borrar filas en social.entrega_evento, para que el historial no se pueda reescribir';

--
-- Name: evento_salida evento_salida_aviso; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER evento_salida_aviso AFTER INSERT ON social.evento_salida FOR EACH STATEMENT EXECUTE FUNCTION social.avisar_evento();

--
-- Name: TRIGGER evento_salida_aviso ON evento_salida; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER evento_salida_aviso ON social.evento_salida IS 'Avisa con pg_notify al servicio de grafo que hay eventos nuevos';

--
-- Name: evento_salida evento_salida_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER evento_salida_solo_insercion BEFORE DELETE OR UPDATE ON social.evento_salida FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER evento_salida_solo_insercion ON evento_salida; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER evento_salida_solo_insercion ON social.evento_salida IS 'Solo inserción: impide modificar o borrar filas en social.evento_salida, para que el historial no se pueda reescribir';

--
-- Name: figura_publica figura_publica_actualizado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER figura_publica_actualizado BEFORE UPDATE ON social.figura_publica FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER figura_publica_actualizado ON figura_publica; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER figura_publica_actualizado ON social.figura_publica IS 'Pone actualizado_en = now() cada vez que cambia una fila de social.figura_publica';

--
-- Name: figura_publica figura_publica_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER figura_publica_salida AFTER INSERT ON social.figura_publica FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER figura_publica_salida ON figura_publica; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER figura_publica_salida ON social.figura_publica IS 'Outbox: anota el cambio de social.figura_publica como evento en la misma transacción, para Neo4j';

--
-- Name: integrante integrante_conservar_administrador; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER integrante_conservar_administrador BEFORE DELETE OR UPDATE OF papel ON social.integrante FOR EACH ROW EXECUTE FUNCTION social.conservar_administrador();

--
-- Name: TRIGGER integrante_conservar_administrador ON integrante; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER integrante_conservar_administrador ON social.integrante IS 'Una comunidad nunca se queda sin administrador';

--
-- Name: integrante integrante_contar; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER integrante_contar AFTER INSERT OR DELETE ON social.integrante FOR EACH ROW EXECUTE FUNCTION social.contar_integrantes();

--
-- Name: TRIGGER integrante_contar ON integrante; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER integrante_contar ON social.integrante IS 'Actualiza total_integrantes de la comunidad';

--
-- Name: integrante integrante_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER integrante_salida AFTER INSERT OR DELETE ON social.integrante FOR EACH ROW EXECUTE FUNCTION social.emitir_evento_comunidad();

--
-- Name: TRIGGER integrante_salida ON integrante; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER integrante_salida ON social.integrante IS 'Outbox: anota quién entra o sale de una comunidad, para Neo4j';

--
-- Name: intento_acceso intento_acceso_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER intento_acceso_solo_insercion BEFORE DELETE OR UPDATE ON social.intento_acceso FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER intento_acceso_solo_insercion ON intento_acceso; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER intento_acceso_solo_insercion ON social.intento_acceso IS 'Solo inserción: impide modificar o borrar filas en social.intento_acceso, para que el historial no se pueda reescribir';

--
-- Name: mencion_figura mencion_figura_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER mencion_figura_salida AFTER INSERT ON social.mencion_figura FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER mencion_figura_salida ON mencion_figura; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER mencion_figura_salida ON social.mencion_figura IS 'Outbox: anota el cambio de social.mencion_figura como evento en la misma transacción, para Neo4j';

--
-- Name: mencion_usuario mencion_usuario_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER mencion_usuario_salida AFTER INSERT ON social.mencion_usuario FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER mencion_usuario_salida ON mencion_usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER mencion_usuario_salida ON social.mencion_usuario IS 'Outbox: anota el cambio de social.mencion_usuario como evento en la misma transacción, para Neo4j';

--
-- Name: propuesta_figura propuesta_figura_transicion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER propuesta_figura_transicion BEFORE UPDATE OF estado ON social.propuesta_figura FOR EACH ROW EXECUTE FUNCTION util.validar_transicion('{"pendiente": ["aceptada", "rechazada"]}');

--
-- Name: TRIGGER propuesta_figura_transicion ON propuesta_figura; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER propuesta_figura_transicion ON social.propuesta_figura IS 'Máquina de estados: solo deja pasar los cambios de estado válidos en social.propuesta_figura';

--
-- Name: publicacion publicacion_actualizado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_actualizado BEFORE UPDATE ON social.publicacion FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER publicacion_actualizado ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_actualizado ON social.publicacion IS 'Pone actualizado_en = now() cada vez que cambia una fila de social.publicacion';

--
-- Name: publicacion publicacion_cambios_permitidos; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_cambios_permitidos BEFORE UPDATE ON social.publicacion FOR EACH ROW EXECUTE FUNCTION social.publicacion_cambios_permitidos();

--
-- Name: TRIGGER publicacion_cambios_permitidos ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_cambios_permitidos ON social.publicacion IS 'El texto de una publicación no se edita: solo se retira';

--
-- Name: publicacion publicacion_comunidad_fija; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_comunidad_fija BEFORE UPDATE OF comunidad_id ON social.publicacion FOR EACH ROW EXECUTE FUNCTION social.comunidad_de_publicacion_fija();

--
-- Name: TRIGGER publicacion_comunidad_fija ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_comunidad_fija ON social.publicacion IS 'Una publicación no cambia de comunidad';

--
-- Name: publicacion publicacion_comunidad_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_comunidad_salida AFTER INSERT ON social.publicacion FOR EACH ROW WHEN ((new.comunidad_id IS NOT NULL)) EXECUTE FUNCTION social.emitir_evento_comunidad();

--
-- Name: TRIGGER publicacion_comunidad_salida ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_comunidad_salida ON social.publicacion IS 'Outbox: anota que la publicación pertenece a una comunidad, para Neo4j';

--
-- Name: publicacion publicacion_contadores; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_contadores AFTER INSERT OR UPDATE OF estado ON social.publicacion FOR EACH ROW EXECUTE FUNCTION social.publicacion_contadores();

--
-- Name: TRIGGER publicacion_contadores ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_contadores ON social.publicacion IS 'Actualiza total_respuestas y total_compartidas de la publicación original';

--
-- Name: publicacion publicacion_en_comunidad; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_en_comunidad BEFORE INSERT ON social.publicacion FOR EACH ROW EXECUTE FUNCTION social.publicacion_en_comunidad();

--
-- Name: TRIGGER publicacion_en_comunidad ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_en_comunidad ON social.publicacion IS 'Solo los integrantes publican o responden dentro de una comunidad';

--
-- Name: publicacion_etiqueta publicacion_etiqueta_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_etiqueta_salida AFTER INSERT ON social.publicacion_etiqueta FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER publicacion_etiqueta_salida ON publicacion_etiqueta; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_etiqueta_salida ON social.publicacion_etiqueta IS 'Outbox: anota el cambio de social.publicacion_etiqueta como evento en la misma transacción, para Neo4j';

--
-- Name: publicacion publicacion_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_salida AFTER INSERT OR UPDATE OF estado ON social.publicacion FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER publicacion_salida ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_salida ON social.publicacion IS 'Outbox: anota el cambio de social.publicacion como evento en la misma transacción, para Neo4j';

--
-- Name: publicacion publicacion_sin_borrado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_sin_borrado BEFORE DELETE ON social.publicacion FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER publicacion_sin_borrado ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_sin_borrado ON social.publicacion IS 'Solo inserción: impide borrar filas en social.publicacion, para que el historial no se pueda reescribir';

--
-- Name: publicacion publicacion_transicion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER publicacion_transicion BEFORE UPDATE OF estado ON social.publicacion FOR EACH ROW EXECUTE FUNCTION util.validar_transicion('{"visible": ["retirada_por_autor", "retirada_por_moderacion"]}');

--
-- Name: TRIGGER publicacion_transicion ON publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER publicacion_transicion ON social.publicacion IS 'Máquina de estados: solo deja pasar los cambios de estado válidos en social.publicacion';

--
-- Name: reaccion reaccion_actualizado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER reaccion_actualizado BEFORE UPDATE ON social.reaccion FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER reaccion_actualizado ON reaccion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER reaccion_actualizado ON social.reaccion IS 'Pone actualizado_en = now() cada vez que cambia una fila de social.reaccion';

--
-- Name: reaccion reaccion_contadores; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER reaccion_contadores AFTER INSERT OR DELETE ON social.reaccion FOR EACH ROW EXECUTE FUNCTION social.reaccion_contadores();

--
-- Name: TRIGGER reaccion_contadores ON reaccion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER reaccion_contadores ON social.reaccion IS 'Actualiza total_reacciones de la publicación';

--
-- Name: reaccion reaccion_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER reaccion_salida AFTER INSERT OR DELETE OR UPDATE OF tipo ON social.reaccion FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER reaccion_salida ON reaccion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER reaccion_salida ON social.reaccion IS 'Outbox: anota el cambio de social.reaccion como evento en la misma transacción, para Neo4j';

--
-- Name: seguimiento seguimiento_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER seguimiento_salida AFTER INSERT OR DELETE ON social.seguimiento FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER seguimiento_salida ON seguimiento; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER seguimiento_salida ON social.seguimiento IS 'Outbox: anota el cambio de social.seguimiento como evento en la misma transacción, para Neo4j';

--
-- Name: sesion sesion_sin_borrado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER sesion_sin_borrado BEFORE DELETE ON social.sesion FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER sesion_sin_borrado ON sesion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER sesion_sin_borrado ON social.sesion IS 'Solo inserción: impide borrar filas en social.sesion, para que el historial no se pueda reescribir';

--
-- Name: sesion sesion_solo_se_revoca; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER sesion_solo_se_revoca BEFORE UPDATE ON social.sesion FOR EACH ROW EXECUTE FUNCTION social.sesion_solo_se_revoca();

--
-- Name: TRIGGER sesion_solo_se_revoca ON sesion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER sesion_solo_se_revoca ON social.sesion IS 'De una sesión solo se puede llenar revocada_en, una vez';

--
-- Name: solicitud_ingreso solicitud_ingreso_transicion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER solicitud_ingreso_transicion BEFORE UPDATE OF estado ON social.solicitud_ingreso FOR EACH ROW EXECUTE FUNCTION util.validar_transicion('{"pendiente": ["aceptada", "rechazada", "retirada"]}');

--
-- Name: TRIGGER solicitud_ingreso_transicion ON solicitud_ingreso; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER solicitud_ingreso_transicion ON social.solicitud_ingreso IS 'Máquina de estados: solo deja pasar los cambios de estado válidos en social.solicitud_ingreso';

--
-- Name: tendencia tendencia_solo_insercion; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER tendencia_solo_insercion BEFORE DELETE OR UPDATE ON social.tendencia FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER tendencia_solo_insercion ON tendencia; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER tendencia_solo_insercion ON social.tendencia IS 'Solo inserción: impide modificar o borrar filas en social.tendencia, para que el historial no se pueda reescribir';

--
-- Name: usuario usuario_actualizado; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_actualizado BEFORE UPDATE ON social.usuario FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER usuario_actualizado ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_actualizado ON social.usuario IS 'Pone actualizado_en = now() cada vez que cambia una fila de social.usuario';

--
-- Name: usuario usuario_conserva_un_admin; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_conserva_un_admin AFTER UPDATE ON social.usuario REFERENCING OLD TABLE AS antes FOR EACH STATEMENT EXECUTE FUNCTION social.conservar_un_admin();

--
-- Name: TRIGGER usuario_conserva_un_admin ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_conserva_un_admin ON social.usuario IS 'Siempre queda al menos un administrador activo';

--
-- Name: usuario usuario_desactivada_es_final; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_desactivada_es_final BEFORE UPDATE OF estado ON social.usuario FOR EACH ROW EXECUTE FUNCTION social.desactivada_es_final();

--
-- Name: TRIGGER usuario_desactivada_es_final ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_desactivada_es_final ON social.usuario IS 'Una cuenta desactivada no vuelve a activarse';

--
-- Name: usuario usuario_normalizar; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_normalizar BEFORE INSERT OR UPDATE ON social.usuario FOR EACH ROW EXECUTE FUNCTION social.usuario_normalizar();

--
-- Name: TRIGGER usuario_normalizar ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_normalizar ON social.usuario IS 'Guarda correo y nombre de usuario en minúsculas';

--
-- Name: usuario usuario_perfil_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_perfil_salida AFTER UPDATE OF nombre_usuario ON social.usuario FOR EACH ROW WHEN ((old.nombre_usuario IS DISTINCT FROM new.nombre_usuario)) EXECUTE FUNCTION social.emitir_perfil_actualizado();

--
-- Name: TRIGGER usuario_perfil_salida ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_perfil_salida ON social.usuario IS 'Outbox: avisa al grafo cuando cambia el nombre de usuario';

--
-- Name: usuario usuario_rol_por_procedimiento; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_rol_por_procedimiento BEFORE UPDATE OF rol ON social.usuario FOR EACH ROW EXECUTE FUNCTION social.rol_solo_por_procedimiento();

--
-- Name: TRIGGER usuario_rol_por_procedimiento ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_rol_por_procedimiento ON social.usuario IS 'El rol solo cambia con asignar_rol, que deja bitácora (auditoría)';

--
-- Name: usuario usuario_salida; Type: TRIGGER; Schema: social; Owner: -
--

CREATE TRIGGER usuario_salida AFTER INSERT OR UPDATE OF estado ON social.usuario FOR EACH ROW EXECUTE FUNCTION social.emitir_evento();

--
-- Name: TRIGGER usuario_salida ON usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TRIGGER usuario_salida ON social.usuario IS 'Outbox: anota el cambio de social.usuario como evento en la misma transacción, para Neo4j';

--
-- Name: articulo articulo_huella; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER articulo_huella BEFORE INSERT ON temas.articulo FOR EACH ROW EXECUTE FUNCTION temas.calcular_huella();

--
-- Name: TRIGGER articulo_huella ON articulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER articulo_huella ON temas.articulo IS 'Calcula la huella del artículo para no guardarlo dos veces';

--
-- Name: articulo articulo_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER articulo_solo_insercion BEFORE DELETE OR UPDATE ON temas.articulo FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER articulo_solo_insercion ON articulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER articulo_solo_insercion ON temas.articulo IS 'Solo inserción: impide modificar o borrar filas en temas.articulo, para que el historial no se pueda reescribir';

--
-- Name: declaracion_reportada declaracion_reportada_salida; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER declaracion_reportada_salida AFTER INSERT ON temas.declaracion_reportada FOR EACH ROW EXECUTE FUNCTION temas.emitir_declaracion();

--
-- Name: TRIGGER declaracion_reportada_salida ON declaracion_reportada; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER declaracion_reportada_salida ON temas.declaracion_reportada IS 'Outbox: manda la declaración reportada a verificar';

--
-- Name: declaracion_reportada declaracion_reportada_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER declaracion_reportada_solo_insercion BEFORE DELETE OR UPDATE ON temas.declaracion_reportada FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER declaracion_reportada_solo_insercion ON declaracion_reportada; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER declaracion_reportada_solo_insercion ON temas.declaracion_reportada IS 'Solo inserción: impide modificar o borrar filas en temas.declaracion_reportada, para que el historial no se pueda reescribir';

--
-- Name: declaracion_reportada declaracion_reportada_validar; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER declaracion_reportada_validar BEFORE INSERT ON temas.declaracion_reportada FOR EACH ROW EXECUTE FUNCTION temas.validar_declaracion();

--
-- Name: TRIGGER declaracion_reportada_validar ON declaracion_reportada; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER declaracion_reportada_validar ON temas.declaracion_reportada IS 'La cita debe aparecer textual en el artículo';

--
-- Name: entrega_evento entrega_evento_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER entrega_evento_solo_insercion BEFORE DELETE OR UPDATE ON temas.entrega_evento FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER entrega_evento_solo_insercion ON entrega_evento; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER entrega_evento_solo_insercion ON temas.entrega_evento IS 'Solo inserción: impide modificar o borrar filas en temas.entrega_evento, para que el historial no se pueda reescribir';

--
-- Name: evento_salida evento_salida_aviso; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER evento_salida_aviso AFTER INSERT ON temas.evento_salida FOR EACH STATEMENT EXECUTE FUNCTION temas.avisar_evento();

--
-- Name: TRIGGER evento_salida_aviso ON evento_salida; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER evento_salida_aviso ON temas.evento_salida IS 'Avisa con pg_notify que hay eventos nuevos de temas';

--
-- Name: evento_salida evento_salida_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER evento_salida_solo_insercion BEFORE DELETE OR UPDATE ON temas.evento_salida FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER evento_salida_solo_insercion ON evento_salida; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER evento_salida_solo_insercion ON temas.evento_salida IS 'Solo inserción: impide modificar o borrar filas en temas.evento_salida, para que el historial no se pueda reescribir';

--
-- Name: imagen_tema imagen_tema_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER imagen_tema_solo_insercion BEFORE DELETE OR UPDATE ON temas.imagen_tema FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER imagen_tema_solo_insercion ON imagen_tema; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER imagen_tema_solo_insercion ON temas.imagen_tema IS 'Solo inserción: impide modificar o borrar filas en temas.imagen_tema, para que el historial no se pueda reescribir';

--
-- Name: medio medio_actualizado; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER medio_actualizado BEFORE UPDATE ON temas.medio FOR EACH ROW EXECUTE FUNCTION util.marcar_actualizado();

--
-- Name: TRIGGER medio_actualizado ON medio; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER medio_actualizado ON temas.medio IS 'Pone actualizado_en = now() cada vez que cambia una fila de temas.medio';

--
-- Name: tema_articulo tema_articulo_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER tema_articulo_solo_insercion BEFORE DELETE OR UPDATE ON temas.tema_articulo FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER tema_articulo_solo_insercion ON tema_articulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER tema_articulo_solo_insercion ON temas.tema_articulo IS 'Solo inserción: impide modificar o borrar filas en temas.tema_articulo, para que el historial no se pueda reescribir';

--
-- Name: tema tema_solo_insercion; Type: TRIGGER; Schema: temas; Owner: -
--

CREATE TRIGGER tema_solo_insercion BEFORE DELETE OR UPDATE ON temas.tema FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER tema_solo_insercion ON tema; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TRIGGER tema_solo_insercion ON temas.tema IS 'Solo inserción: impide modificar o borrar filas en temas.tema, para que el historial no se pueda reescribir';

--
-- Name: afirmacion afirmacion_cambios_permitidos; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER afirmacion_cambios_permitidos BEFORE UPDATE ON verificacion.afirmacion FOR EACH ROW EXECUTE FUNCTION verificacion.afirmacion_cambios_permitidos();

--
-- Name: TRIGGER afirmacion_cambios_permitidos ON afirmacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER afirmacion_cambios_permitidos ON verificacion.afirmacion IS 'De una afirmación solo cambia su estado';

--
-- Name: afirmacion afirmacion_destino_existe; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER afirmacion_destino_existe BEFORE INSERT ON verificacion.afirmacion FOR EACH ROW EXECUTE FUNCTION verificacion.afirmacion_destino_existe();

--
-- Name: TRIGGER afirmacion_destino_existe ON afirmacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER afirmacion_destino_existe ON verificacion.afirmacion IS 'El texto de donde sale la afirmación debe existir (integridad entre esquemas)';

--
-- Name: afirmacion afirmacion_sin_borrado; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER afirmacion_sin_borrado BEFORE DELETE ON verificacion.afirmacion FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER afirmacion_sin_borrado ON afirmacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER afirmacion_sin_borrado ON verificacion.afirmacion IS 'Solo inserción: impide borrar filas en verificacion.afirmacion, para que el historial no se pueda reescribir';

--
-- Name: afirmacion afirmacion_transicion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER afirmacion_transicion BEFORE UPDATE OF estado ON verificacion.afirmacion FOR EACH ROW EXECUTE FUNCTION util.validar_transicion('{"extraida": ["verificada", "no_verificable", "requiere_revision"],
          "verificada": ["requiere_revision", "no_verificable"],
          "no_verificable": ["requiere_revision", "verificada"],
          "requiere_revision": ["verificada", "no_verificable"]}');

--
-- Name: TRIGGER afirmacion_transicion ON afirmacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER afirmacion_transicion ON verificacion.afirmacion IS 'Máquina de estados: solo deja pasar los cambios de estado válidos en verificacion.afirmacion';

--
-- Name: consulta_externa consulta_externa_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER consulta_externa_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.consulta_externa FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER consulta_externa_solo_insercion ON consulta_externa; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER consulta_externa_solo_insercion ON verificacion.consulta_externa IS 'Solo inserción: impide modificar o borrar filas en verificacion.consulta_externa, para que el historial no se pueda reescribir';

--
-- Name: enlace enlace_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER enlace_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.enlace FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER enlace_solo_insercion ON enlace; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER enlace_solo_insercion ON verificacion.enlace IS 'Solo inserción: impide modificar o borrar filas en verificacion.enlace, para que el historial no se pueda reescribir';

--
-- Name: entrega_evento entrega_evento_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER entrega_evento_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.entrega_evento FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER entrega_evento_solo_insercion ON entrega_evento; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER entrega_evento_solo_insercion ON verificacion.entrega_evento IS 'Solo inserción: impide modificar o borrar filas en verificacion.entrega_evento, para que el historial no se pueda reescribir';

--
-- Name: evento_salida evento_salida_aviso; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER evento_salida_aviso AFTER INSERT ON verificacion.evento_salida FOR EACH STATEMENT EXECUTE FUNCTION verificacion.avisar_evento();

--
-- Name: TRIGGER evento_salida_aviso ON evento_salida; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER evento_salida_aviso ON verificacion.evento_salida IS 'Avisa con pg_notify que hay eventos nuevos de verificación';

--
-- Name: evento_salida evento_salida_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER evento_salida_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.evento_salida FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER evento_salida_solo_insercion ON evento_salida; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER evento_salida_solo_insercion ON verificacion.evento_salida IS 'Solo inserción: impide modificar o borrar filas en verificacion.evento_salida, para que el historial no se pueda reescribir';

--
-- Name: evidencia evidencia_observacion_aceptada; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER evidencia_observacion_aceptada BEFORE INSERT ON verificacion.evidencia FOR EACH ROW EXECUTE FUNCTION verificacion.evidencia_observacion_aceptada();

--
-- Name: TRIGGER evidencia_observacion_aceptada ON evidencia; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER evidencia_observacion_aceptada ON verificacion.evidencia IS 'Solo un dato oficial aceptado puede ser evidencia';

--
-- Name: evidencia evidencia_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER evidencia_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.evidencia FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER evidencia_solo_insercion ON evidencia; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER evidencia_solo_insercion ON verificacion.evidencia IS 'Solo inserción: impide modificar o borrar filas en verificacion.evidencia, para que el historial no se pueda reescribir';

--
-- Name: verificacion explicacion_cifras_respaldadas; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE CONSTRAINT TRIGGER explicacion_cifras_respaldadas AFTER INSERT ON verificacion.verificacion DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION verificacion.explicacion_cifras_respaldadas();

--
-- Name: TRIGGER explicacion_cifras_respaldadas ON verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER explicacion_cifras_respaldadas ON verificacion.verificacion IS 'Diferido: la explicación no puede citar números que no estén en la evidencia';

--
-- Name: fragmento_enlace fragmento_enlace_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER fragmento_enlace_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.fragmento_enlace FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER fragmento_enlace_solo_insercion ON fragmento_enlace; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER fragmento_enlace_solo_insercion ON verificacion.fragmento_enlace IS 'Solo inserción: impide modificar o borrar filas en verificacion.fragmento_enlace, para que el historial no se pueda reescribir';

--
-- Name: guia_redactada guia_redactada_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER guia_redactada_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.guia_redactada FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER guia_redactada_solo_insercion ON guia_redactada; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER guia_redactada_solo_insercion ON verificacion.guia_redactada IS 'Solo inserción: impide modificar o borrar filas en verificacion.guia_redactada, para que el historial no se pueda reescribir';

--
-- Name: resultado_prueba resultado_prueba_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER resultado_prueba_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.resultado_prueba FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER resultado_prueba_solo_insercion ON resultado_prueba; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER resultado_prueba_solo_insercion ON verificacion.resultado_prueba IS 'Solo inserción: impide modificar o borrar filas en verificacion.resultado_prueba, para que el historial no se pueda reescribir';

--
-- Name: revision_humana revision_humana_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER revision_humana_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.revision_humana FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER revision_humana_solo_insercion ON revision_humana; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER revision_humana_solo_insercion ON verificacion.revision_humana IS 'Solo inserción: impide modificar o borrar filas en verificacion.revision_humana, para que el historial no se pueda reescribir';

--
-- Name: revision_humana revision_por_verificador; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER revision_por_verificador BEFORE INSERT ON verificacion.revision_humana FOR EACH ROW EXECUTE FUNCTION verificacion.revision_por_verificador();

--
-- Name: TRIGGER revision_por_verificador ON revision_humana; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER revision_por_verificador ON verificacion.revision_humana IS 'Solo un verificador o administrador puede revisar';

--
-- Name: verificacion_externa verificacion_externa_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER verificacion_externa_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.verificacion_externa FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER verificacion_externa_solo_insercion ON verificacion_externa; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER verificacion_externa_solo_insercion ON verificacion.verificacion_externa IS 'Solo inserción: impide modificar o borrar filas en verificacion.verificacion_externa, para que el historial no se pueda reescribir';

--
-- Name: verificacion verificacion_refresca_conclusiones; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER verificacion_refresca_conclusiones AFTER INSERT ON verificacion.verificacion FOR EACH STATEMENT EXECUTE FUNCTION verificacion.refrescar_conclusiones();

--
-- Name: TRIGGER verificacion_refresca_conclusiones ON verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER verificacion_refresca_conclusiones ON verificacion.verificacion IS 'Refresca la vista materializada conclusiones_por_indicador';

--
-- Name: verificacion verificacion_salida; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER verificacion_salida AFTER INSERT ON verificacion.verificacion FOR EACH ROW EXECUTE FUNCTION verificacion.emitir_verificacion();

--
-- Name: TRIGGER verificacion_salida ON verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER verificacion_salida ON verificacion.verificacion IS 'Outbox: publica la verificación para el grafo y la página';

--
-- Name: verificacion verificacion_serie_existe; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER verificacion_serie_existe BEFORE INSERT ON verificacion.verificacion FOR EACH ROW EXECUTE FUNCTION verificacion.verificacion_serie_existe();

--
-- Name: TRIGGER verificacion_serie_existe ON verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER verificacion_serie_existe ON verificacion.verificacion IS 'La serie citada debe existir y estar aprobada';

--
-- Name: verificacion verificacion_solo_insercion; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE TRIGGER verificacion_solo_insercion BEFORE DELETE OR UPDATE ON verificacion.verificacion FOR EACH ROW EXECUTE FUNCTION util.prohibir_cambios();

--
-- Name: TRIGGER verificacion_solo_insercion ON verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER verificacion_solo_insercion ON verificacion.verificacion IS 'Solo inserción: impide modificar o borrar filas en verificacion.verificacion, para que el historial no se pueda reescribir';

--
-- Name: verificacion verificacion_tiene_evidencia; Type: TRIGGER; Schema: verificacion; Owner: -
--

CREATE CONSTRAINT TRIGGER verificacion_tiene_evidencia AFTER INSERT ON verificacion.verificacion DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION verificacion.verificacion_tiene_evidencia();

--
-- Name: TRIGGER verificacion_tiene_evidencia ON verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TRIGGER verificacion_tiene_evidencia ON verificacion.verificacion IS 'Diferido: una conclusión con dato debe tener evidencia';
