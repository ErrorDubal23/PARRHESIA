-- 03_procedures.sql · Procedimientos almacenados
-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py (2026-11-30).
-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'
-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.

--
-- Name: configurar_credencial(text, text, boolean); Type: PROCEDURE; Schema: ia; Owner: -
--

CREATE PROCEDURE ia.configurar_credencial(IN p_alias text, IN p_proveedor text, IN p_habilitada boolean)
    LANGUAGE sql
    AS $$
    INSERT INTO ia.credencial (alias, proveedor, habilitada) VALUES (p_alias, p_proveedor, p_habilitada)
    ON CONFLICT (alias) DO UPDATE SET proveedor = EXCLUDED.proveedor, habilitada = EXCLUDED.habilitada;
$$;

--
-- Name: encolar_trabajo(text, text, jsonb, text, uuid, boolean); Type: PROCEDURE; Schema: ia; Owner: -
--

CREATE PROCEDURE ia.encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
DECLARE
    v_huella text := encode(sha256(convert_to(p_entrada::text, 'UTF8')), 'hex');
BEGIN
    -- Terminado (caché) o fallido (definitivo): se devuelve el que ya existe.
    SELECT id, estado = 'terminado' INTO p_trabajo_id, p_desde_cache FROM ia.trabajo
    WHERE tipo = p_tipo AND version_prompt = p_version_prompt AND huella_entrada = v_huella
      AND proveedor IS NOT DISTINCT FROM p_proveedor AND estado IN ('terminado', 'fallido')
    ORDER BY (estado = 'terminado') DESC, creado_en DESC
    LIMIT 1;
    IF FOUND THEN
        RETURN;
    END IF;
    p_desde_cache := false;
    INSERT INTO ia.trabajo (tipo, version_prompt, entrada, proveedor)
    VALUES (p_tipo, p_version_prompt, p_entrada, p_proveedor)
    ON CONFLICT (tipo, version_prompt, coalesce(proveedor, ''), huella_entrada) WHERE estado IN ('en_cola', 'en_curso')
    DO NOTHING
    RETURNING id INTO p_trabajo_id;
    IF p_trabajo_id IS NULL THEN
        SELECT id INTO p_trabajo_id FROM ia.trabajo
        WHERE tipo = p_tipo AND version_prompt = p_version_prompt AND huella_entrada = v_huella
          AND proveedor IS NOT DISTINCT FROM p_proveedor AND estado IN ('en_cola', 'en_curso');
    END IF;
END;
$$;

--
-- Name: registrar_intento(uuid, text, text, text, integer, integer, text, jsonb, interval, timestamp with time zone); Type: PROCEDURE; Schema: ia; Owner: -
--

CREATE PROCEDURE ia.registrar_intento(IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_numero     smallint;
    v_proveedor  text;
    v_fallos     int;
    v_libre      text;
BEGIN
    PERFORM 1 FROM ia.trabajo WHERE id = p_trabajo_id AND estado = 'en_curso' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'trabajo_no_en_curso: el trabajo % no está en curso', p_trabajo_id;
    END IF;
    IF p_resultado = 'ok' AND p_salida IS NULL THEN
        RAISE EXCEPTION 'salida_faltante: un intento exitoso necesita su salida validada';
    END IF;

    SELECT coalesce(max(numero), 0) + 1 INTO v_numero FROM ia.intento WHERE trabajo_id = p_trabajo_id;
    INSERT INTO ia.intento (trabajo_id, numero, credencial_alias, modelo, resultado,
                            tokens_entrada, tokens_salida, error, iniciado_en)
    VALUES (p_trabajo_id, v_numero, p_alias, p_modelo, p_resultado,
            p_tokens_entrada, p_tokens_salida, p_error, p_iniciado_en);

    IF p_resultado = 'ok' THEN
        UPDATE ia.trabajo SET estado = 'terminado', salida = p_salida, terminado_en = now()
        WHERE id = p_trabajo_id;

    ELSIF p_resultado = 'limite_alcanzado' THEN
        UPDATE ia.credencial SET pausada_hasta = now() + coalesce(p_esperar, interval '60 seconds')
        WHERE alias = p_alias
        RETURNING proveedor INTO v_proveedor;
        v_libre := ia.elegir_credencial(v_proveedor);
        UPDATE ia.trabajo
        SET estado = 'en_cola',
            proximo_intento_en = CASE
                WHEN v_libre IS NOT NULL THEN now()
                ELSE (SELECT min(pausada_hasta) FROM ia.credencial
                      WHERE proveedor = v_proveedor AND habilitada AND pausada_hasta > now())
            END
        WHERE id = p_trabajo_id;

    ELSE
        SELECT count(*) INTO v_fallos FROM ia.intento
        WHERE trabajo_id = p_trabajo_id AND resultado IN ('error_proveedor', 'salida_invalida');
        IF v_fallos >= 5 THEN
            UPDATE ia.trabajo SET estado = 'fallido', terminado_en = now() WHERE id = p_trabajo_id;
        ELSE
            UPDATE ia.trabajo
            SET estado = 'en_cola', proximo_intento_en = now() + make_interval(secs => 2 ^ v_fallos)
            WHERE id = p_trabajo_id;
        END IF;
    END IF;
END;
$$;

--
-- Name: cerrar_alerta(uuid, text, text); Type: PROCEDURE; Schema: oficial; Owner: -
--

CREATE PROCEDURE oficial.cerrar_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF coalesce(trim(p_motivo), '') = '' THEN
        RAISE EXCEPTION 'alerta_sin_motivo: cerrar una alerta exige un motivo';
    END IF;
    PERFORM 1 FROM oficial.alerta WHERE id = p_alerta_id AND estado = 'abierta' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'alerta_no_abierta: la alerta % no existe o ya está cerrada', p_alerta_id;
    END IF;
    UPDATE oficial.alerta SET estado = 'cerrada' WHERE id = p_alerta_id;
    INSERT INTO oficial.evento_alerta (alerta_id, evento, actor, motivo)
    VALUES (p_alerta_id, 'cerrada', p_actor, p_motivo);
END;
$$;

--
-- Name: reabrir_alerta(uuid, text, text); Type: PROCEDURE; Schema: oficial; Owner: -
--

CREATE PROCEDURE oficial.reabrir_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF coalesce(trim(p_motivo), '') = '' THEN
        RAISE EXCEPTION 'alerta_sin_motivo: reabrir una alerta exige un motivo';
    END IF;
    PERFORM 1 FROM oficial.alerta WHERE id = p_alerta_id AND estado = 'cerrada' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'alerta_no_cerrada: la alerta % no existe o ya está abierta', p_alerta_id;
    END IF;
    UPDATE oficial.alerta SET estado = 'abierta' WHERE id = p_alerta_id;
    INSERT INTO oficial.evento_alerta (alerta_id, evento, actor, motivo)
    VALUES (p_alerta_id, 'reabierta', p_actor, p_motivo);
END;
$$;

--
-- Name: actualizar_perfil(uuid, text, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.actualizar_perfil(IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    UPDATE social.usuario SET
        nombre_visible = coalesce(trim(p_nombre_visible), nombre_visible),
        nombre_usuario = coalesce(lower(trim(p_nombre_usuario)), nombre_usuario),
        biografia = CASE WHEN p_biografia IS NULL THEN biografia ELSE nullif(trim(p_biografia), '') END,
        actualizado_en = now()
    WHERE id = p_usuario_id AND estado = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
END;
$$;

--
-- Name: asignar_papel(uuid, uuid, uuid, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.asignar_papel(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF NOT coalesce(social.puede(p_comunidad_id, p_actor, 'asignar_papeles'), false) THEN
        RAISE EXCEPTION 'sin_permiso: solo un administrador asigna papeles';
    END IF;
    UPDATE social.integrante SET papel = p_papel WHERE comunidad_id = p_comunidad_id AND usuario_id = p_usuario;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'no_integrante: esa persona no pertenece a la comunidad';
    END IF;
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, afectado_id, datos)
    VALUES (p_comunidad_id, p_actor, 'papel_asignado', p_usuario, jsonb_build_object('papel', p_papel));
END;
$$;

--
-- Name: asignar_rol(uuid, uuid, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.asignar_rol(IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
BEGIN
    IF coalesce(social.rol_usuario(p_actor), '') <> 'admin' THEN
        RAISE EXCEPTION 'sin_permiso: solo un administrador asigna roles';
    END IF;
    PERFORM social._cambiar_rol(p_actor, p_usuario, p_rol, p_motivo);
END;
$$;

--
-- Name: asignar_rol_consola(uuid, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.asignar_rol_consola(IN p_usuario uuid, IN p_rol text, IN p_motivo text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM social._cambiar_rol(NULL, p_usuario, p_rol, p_motivo);
END;
$$;

--
-- Name: cambiar_clave(uuid, text, uuid, integer); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.cambiar_clave(IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    UPDATE social.usuario SET clave_hash = p_clave_hash, actualizado_en = now()
    WHERE id = p_usuario_id AND estado = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    UPDATE social.sesion SET revocada_en = now()
    WHERE usuario_id = p_usuario_id AND jti <> p_jti_actual AND revocada_en IS NULL;
    GET DIAGNOSTICS p_cerradas = ROW_COUNT;
END;
$$;

--
-- Name: cambiar_correo(uuid, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.cambiar_correo(IN p_usuario_id uuid, IN p_correo text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    UPDATE social.usuario SET correo = lower(trim(p_correo)), actualizado_en = now()
    WHERE id = p_usuario_id AND estado = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
END;
$$;

--
-- Name: cerrar_sesion(uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.cerrar_sesion(IN p_jti uuid)
    LANGUAGE sql
    AS $$
    UPDATE social.sesion SET revocada_en = now() WHERE jti = p_jti AND revocada_en IS NULL;
$$;

--
-- Name: configurar_comunidad(uuid, uuid, text, text, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.configurar_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF NOT coalesce(social.puede(p_comunidad_id, p_actor, 'configurar'), false) THEN
        RAISE EXCEPTION 'sin_permiso: solo un administrador configura la comunidad';
    END IF;
    UPDATE social.comunidad SET
        nombre = coalesce(trim(p_nombre), nombre),
        descripcion = coalesce(trim(p_descripcion), descripcion),
        reglas = CASE WHEN p_reglas IS NULL THEN reglas ELSE nullif(trim(p_reglas), '') END,
        privacidad = coalesce(p_privacidad, privacidad),
        actualizada_en = now()
    WHERE id = p_comunidad_id;
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, datos)
    VALUES (p_comunidad_id, p_actor, 'configurada',
            jsonb_strip_nulls(jsonb_build_object('nombre', p_nombre, 'privacidad', p_privacidad,
                                                 'descripcion', p_descripcion IS NOT NULL, 'reglas', p_reglas IS NOT NULL)));
END;
$$;

--
-- Name: crear_comunidad(uuid, text, text, text, text, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.crear_comunidad(IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF social.rol_usuario(p_creador) IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    INSERT INTO social.comunidad (nombre, descripcion, reglas, privacidad, creada_por)
    VALUES (trim(p_nombre), trim(p_descripcion), nullif(trim(p_reglas), ''), p_privacidad, p_creador)
    RETURNING id INTO p_comunidad_id;
    INSERT INTO social.integrante (comunidad_id, usuario_id, papel) VALUES (p_comunidad_id, p_creador, 'administrador');
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion) VALUES (p_comunidad_id, p_creador, 'creada');
END;
$$;

--
-- Name: crear_figura(uuid, text, text, text, date, date, text, text, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.crear_figura(IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF NOT social.puede_gestionar_figuras(p_actor) THEN
        RAISE EXCEPTION 'sin_permiso: solo verificadores y administradores registran figuras públicas';
    END IF;
    IF nullif(trim(p_cargo), '') IS NULL OR p_url_fuente_cargo IS NULL THEN
        RAISE EXCEPTION 'cargo_sin_fuente: el cargo y su fuente oficial son obligatorios';
    END IF;
    INSERT INTO social.figura_publica (nombre_completo, cargo, url_fuente_cargo, cargo_desde, cargo_hasta,
                                       partido, url_fuente_partido, creada_por)
    VALUES (regexp_replace(trim(p_nombre), '\s+', ' ', 'g'), trim(p_cargo), trim(p_url_fuente_cargo), p_cargo_desde, p_cargo_hasta,
            nullif(trim(p_partido), ''), CASE WHEN nullif(trim(p_partido), '') IS NULL THEN NULL ELSE trim(p_url_fuente_partido) END,
            p_actor)
    RETURNING id INTO p_figura_id;
    INSERT INTO social.bitacora_figura (figura_id, actor_id, accion, cambios)
    VALUES (p_figura_id, p_actor, 'creada', jsonb_build_object('nombre_completo', p_nombre, 'cargo', p_cargo));
END;
$$;

--
-- Name: dejar_de_seguir(uuid, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.dejar_de_seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid)
    LANGUAGE sql
    AS $$
    DELETE FROM social.seguimiento WHERE seguidor_id = p_seguidor_id AND seguido_id = p_seguido_id;
$$;

--
-- Name: desactivar_cuenta(uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.desactivar_cuenta(IN p_usuario_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    UPDATE social.usuario SET estado = 'desactivada', actualizado_en = now()
    WHERE id = p_usuario_id AND estado = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    UPDATE social.sesion SET revocada_en = now() WHERE usuario_id = p_usuario_id AND revocada_en IS NULL;
END;
$$;

--
-- Name: editar_figura(uuid, uuid, text, text, text, date, date, text, text, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.editar_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    antes social.figura_publica;
    despues social.figura_publica;
    v_cambios jsonb := '{}';
    v_campo text;
BEGIN
    IF NOT social.puede_gestionar_figuras(p_actor) THEN
        RAISE EXCEPTION 'sin_permiso: solo verificadores y administradores editan figuras públicas';
    END IF;
    SELECT * INTO antes FROM social.figura_publica WHERE id = p_figura_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'figura_inexistente: no existe esa figura pública';
    END IF;
    UPDATE social.figura_publica SET
        nombre_completo = coalesce(regexp_replace(trim(p_nombre), '\s+', ' ', 'g'), nombre_completo),
        cargo = coalesce(trim(p_cargo), cargo),
        url_fuente_cargo = coalesce(trim(p_url_fuente_cargo), url_fuente_cargo),
        cargo_desde = coalesce(p_cargo_desde, cargo_desde),
        cargo_hasta = coalesce(p_cargo_hasta, cargo_hasta),
        partido = CASE WHEN p_partido IS NULL THEN partido ELSE nullif(trim(p_partido), '') END,
        url_fuente_partido = CASE WHEN p_partido IS NULL THEN coalesce(trim(p_url_fuente_partido), url_fuente_partido)
                                  WHEN nullif(trim(p_partido), '') IS NULL THEN NULL
                                  ELSE coalesce(trim(p_url_fuente_partido), url_fuente_partido) END,
        estado = coalesce(p_estado, estado),
        actualizado_en = now()
    WHERE id = p_figura_id
    RETURNING * INTO despues;
    FOREACH v_campo IN ARRAY ARRAY['nombre_completo', 'cargo', 'url_fuente_cargo', 'cargo_desde', 'cargo_hasta',
                                   'partido', 'url_fuente_partido', 'estado'] LOOP
        IF to_jsonb(antes) -> v_campo IS DISTINCT FROM to_jsonb(despues) -> v_campo THEN
            v_cambios := v_cambios || jsonb_build_object(v_campo, jsonb_build_object('antes', to_jsonb(antes) -> v_campo,
                                                                                      'despues', to_jsonb(despues) -> v_campo));
        END IF;
    END LOOP;
    IF v_cambios <> '{}' THEN
        INSERT INTO social.bitacora_figura (figura_id, actor_id, accion, cambios, motivo)
        VALUES (p_figura_id, p_actor,
                CASE WHEN antes.estado <> despues.estado THEN (CASE despues.estado WHEN 'archivada' THEN 'archivada' ELSE 'reactivada' END)
                     ELSE 'editada' END,
                v_cambios, nullif(trim(p_motivo), ''));
    END IF;
END;
$$;

--
-- Name: entrar_a_comunidad(uuid, uuid, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.entrar_a_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    v_privacidad text;
BEGIN
    IF social.rol_usuario(p_usuario) IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    SELECT privacidad INTO v_privacidad FROM social.comunidad WHERE id = p_comunidad_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'comunidad_inexistente: no existe esa comunidad';
    END IF;
    IF social.mi_papel(p_comunidad_id, p_usuario) IS NOT NULL THEN
        p_resultado := 'ya_integrante';
    ELSIF v_privacidad = 'publica' THEN
        INSERT INTO social.integrante (comunidad_id, usuario_id) VALUES (p_comunidad_id, p_usuario);
        INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, afectado_id) VALUES (p_comunidad_id, p_usuario, 'ingreso', p_usuario);
        p_resultado := 'integrante';
    ELSE
        INSERT INTO social.solicitud_ingreso (comunidad_id, usuario_id, mensaje)
        VALUES (p_comunidad_id, p_usuario, nullif(trim(p_mensaje), ''))
        ON CONFLICT (comunidad_id, usuario_id) WHERE estado = 'pendiente' DO NOTHING;
        p_resultado := 'solicitud';
    END IF;
END;
$$;

--
-- Name: expulsar_de_comunidad(uuid, uuid, uuid, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.expulsar_de_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    v_papel_actor text := social.mi_papel(p_comunidad_id, p_actor);
    v_papel text := social.mi_papel(p_comunidad_id, p_usuario);
BEGIN
    IF NOT coalesce(social.puede(p_comunidad_id, p_actor, 'gestionar_integrantes'), false) THEN
        RAISE EXCEPTION 'sin_permiso: solo quien gestiona integrantes puede expulsar';
    END IF;
    IF v_papel IS NULL THEN
        RAISE EXCEPTION 'no_integrante: esa persona no pertenece a la comunidad';
    END IF;
    IF p_actor = p_usuario THEN
        RAISE EXCEPTION 'sin_permiso: para irte, usa salir de la comunidad';
    END IF;
    IF v_papel IN ('gestor', 'administrador') AND v_papel_actor <> 'administrador' THEN
        RAISE EXCEPTION 'sin_permiso: solo un administrador expulsa a gestores o administradores';
    END IF;
    IF length(trim(coalesce(p_motivo, ''))) < 10 THEN
        RAISE EXCEPTION 'motivo_requerido: expulsar exige un motivo de al menos 10 caracteres';
    END IF;
    DELETE FROM social.integrante WHERE comunidad_id = p_comunidad_id AND usuario_id = p_usuario;
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, afectado_id, motivo)
    VALUES (p_comunidad_id, p_actor, 'expulsion', p_usuario, trim(p_motivo));
END;
$$;

--
-- Name: fijar_foto(uuid, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.fijar_foto(IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    SELECT foto INTO p_anterior FROM social.usuario WHERE id = p_usuario_id AND estado = 'activo' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    UPDATE social.usuario SET foto = p_foto, actualizado_en = now() WHERE id = p_usuario_id;
END;
$$;

--
-- Name: fijar_foto_figura(uuid, uuid, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.fijar_foto_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF NOT social.puede_gestionar_figuras(p_actor) THEN
        RAISE EXCEPTION 'sin_permiso: solo verificadores y administradores cambian la foto';
    END IF;
    SELECT foto INTO p_anterior FROM social.figura_publica WHERE id = p_figura_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'figura_inexistente: no existe esa figura pública';
    END IF;
    UPDATE social.figura_publica SET foto = p_foto, actualizado_en = now() WHERE id = p_figura_id;
    INSERT INTO social.bitacora_figura (figura_id, actor_id, accion) VALUES (p_figura_id, p_actor, 'foto');
END;
$$;

--
-- Name: fijar_imagen_comunidad(uuid, uuid, text, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.fijar_imagen_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF NOT coalesce(social.puede(p_comunidad_id, p_actor, 'configurar'), false) THEN
        RAISE EXCEPTION 'sin_permiso: solo un administrador cambia la imagen';
    END IF;
    SELECT imagen INTO p_anterior FROM social.comunidad WHERE id = p_comunidad_id FOR UPDATE;
    UPDATE social.comunidad SET imagen = p_imagen, actualizada_en = now() WHERE id = p_comunidad_id;
END;
$$;

--
-- Name: fijar_publicacion(uuid, uuid, boolean); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.fijar_publicacion(IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    v_comunidad uuid;
BEGIN
    SELECT comunidad_id INTO v_comunidad FROM social.publicacion WHERE id = p_publicacion_id AND estado = 'visible' FOR UPDATE;
    IF v_comunidad IS NULL THEN
        RAISE EXCEPTION 'publicacion_no_visible: solo se fijan publicaciones visibles de una comunidad';
    END IF;
    IF NOT coalesce(social.puede(v_comunidad, p_actor, 'moderar'), false) THEN
        RAISE EXCEPTION 'sin_permiso: solo quien modera puede fijar publicaciones';
    END IF;
    PERFORM 1 FROM social.comunidad WHERE id = v_comunidad FOR UPDATE;   -- el límite de 3 se revisa sin carreras
    IF p_fijar AND (SELECT count(*) FROM social.publicacion WHERE comunidad_id = v_comunidad AND fijada_en IS NOT NULL
                    AND id <> p_publicacion_id) >= 3 THEN
        RAISE EXCEPTION 'limite_fijadas: una comunidad puede fijar hasta 3 publicaciones';
    END IF;
    UPDATE social.publicacion SET fijada_en = CASE WHEN p_fijar THEN now() END WHERE id = p_publicacion_id;
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, publicacion_id)
    VALUES (v_comunidad, p_actor, CASE WHEN p_fijar THEN 'publicacion_fijada' ELSE 'publicacion_desfijada' END, p_publicacion_id);
END;
$$;

--
-- Name: iniciar_sesion(uuid, text, interval, uuid, timestamp with time zone); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.iniciar_sesion(IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF social.rol_usuario(p_usuario_id) IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    INSERT INTO social.sesion (usuario_id, agente, vence_en)
    VALUES (p_usuario_id, left(p_agente, 300), now() + p_duracion)
    RETURNING jti, vence_en INTO p_jti, p_vence_en;
END;
$$;

--
-- Name: marcar_entregados(text, bigint[]); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[])
    LANGUAGE sql
    AS $$
    INSERT INTO social.entrega_evento (evento_id, consumidor)
    SELECT unnest(p_eventos), p_consumidor
    ON CONFLICT DO NOTHING;
$$;

--
-- Name: proponer_figura(uuid, text, text, text, text, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.proponer_figura(IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    IF social.rol_usuario(p_usuario) IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    IF EXISTS (SELECT 1 FROM social.figura_publica WHERE util.nombre_comparable(nombre_completo) = util.nombre_comparable(p_nombre)) THEN
        RAISE EXCEPTION 'figura_ya_registrada: esa figura pública ya tiene ficha';
    END IF;
    INSERT INTO social.propuesta_figura (propuesta_por, nombre_completo, cargo, url_fuente, nota)
    VALUES (p_usuario, trim(p_nombre), trim(p_cargo), trim(p_url_fuente), nullif(trim(p_nota), ''))
    RETURNING id INTO p_propuesta_id;
END;
$$;

--
-- Name: publicar(uuid, text, uuid, uuid, uuid[], uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.publicar(IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_etiqueta text;
BEGIN
    PERFORM 1 FROM social.usuario WHERE id = p_autor_id AND estado = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'autor_inactivo: la cuenta no existe o no está activa';
    END IF;

    -- No se responde ni se comparte una publicación retirada. El bloqueo impide que la retiren mientras esta
    -- transacción la usa. Es de escritura (FOR NO KEY UPDATE, 0037) porque el contador de la publicación de destino
    -- se actualiza al final: con un bloqueo compartido, dos respuestas simultáneas se bloqueaban mutuamente.
    IF p_responde_a_id IS NOT NULL OR p_comparte_id IS NOT NULL THEN
        PERFORM 1 FROM social.publicacion
        WHERE id = coalesce(p_responde_a_id, p_comparte_id) AND estado = 'visible'
        FOR NO KEY UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'publicacion_destino_no_visible: la publicación no existe o fue retirada';
        END IF;
    END IF;

    INSERT INTO social.publicacion (autor_id, texto, responde_a_id, comparte_id)
    VALUES (p_autor_id, nullif(trim(p_texto), ''), p_responde_a_id, p_comparte_id)
    RETURNING id INTO p_publicacion_id;

    FOREACH v_etiqueta IN ARRAY social.extraer_etiquetas(p_texto) LOOP
        INSERT INTO social.etiqueta (nombre) VALUES (v_etiqueta) ON CONFLICT (nombre) DO NOTHING;
        INSERT INTO social.publicacion_etiqueta (publicacion_id, etiqueta_id)
        SELECT p_publicacion_id, e.id FROM social.etiqueta e WHERE e.nombre = v_etiqueta;
    END LOOP;

    -- Solo se guardan menciones de cuentas que existen.
    INSERT INTO social.mencion_usuario (publicacion_id, usuario_id)
    SELECT p_publicacion_id, u.id FROM social.usuario u
    WHERE u.nombre_usuario = ANY (social.extraer_menciones(p_texto));

    -- Las figuras se eligen de una lista en la app; la llave foránea rechaza una que no exista.
    INSERT INTO social.mencion_figura (publicacion_id, figura_id)
    SELECT DISTINCT p_publicacion_id, f FROM unnest(coalesce(p_figuras_ids, '{}')) AS f;
END;
$$;

--
-- Name: publicar_en_comunidad(uuid, uuid, text, uuid[], uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.publicar_en_comunidad(IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    PERFORM set_config('parrhesia.comunidad', p_comunidad_id::text, true);
    CALL social.publicar(p_autor, p_texto, NULL, NULL, p_figuras_ids, p_publicacion_id);
    PERFORM set_config('parrhesia.comunidad', '', true);
END;
$$;

--
-- Name: quitar_reaccion(uuid, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.quitar_reaccion(IN p_publicacion_id uuid, IN p_usuario_id uuid)
    LANGUAGE sql
    AS $$
    DELETE FROM social.reaccion WHERE publicacion_id = p_publicacion_id AND usuario_id = p_usuario_id;
$$;

--
-- Name: reaccionar(uuid, uuid, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.reaccionar(IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF social.rol_usuario(p_usuario_id) IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: la cuenta no existe o no está activa';
    END IF;
    -- Bloqueo de escritura desde el inicio (0037): el contador de reacciones de esta publicación se actualiza al
    -- final, y con un bloqueo compartido dos reacciones simultáneas se bloqueaban mutuamente (deadlock).
    PERFORM 1 FROM social.publicacion WHERE id = p_publicacion_id AND estado = 'visible' FOR NO KEY UPDATE;
    IF NOT FOUND OR NOT coalesce(social.puede_ver_publicacion(p_publicacion_id, p_usuario_id), false) THEN
        RAISE EXCEPTION 'publicacion_no_visible: la publicación no existe o fue retirada';
    END IF;
    -- Cambiar de "me gusta" a "útil" actualiza la misma fila: no suma dos reacciones.
    INSERT INTO social.reaccion (publicacion_id, usuario_id, tipo) VALUES (p_publicacion_id, p_usuario_id, p_tipo)
    ON CONFLICT (publicacion_id, usuario_id) DO UPDATE SET tipo = EXCLUDED.tipo
        WHERE social.reaccion.tipo IS DISTINCT FROM EXCLUDED.tipo;
END;
$$;

--
-- Name: registrar_declaracion(uuid, uuid, text, date, text, text, text[], uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.registrar_declaracion(IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_etiqueta text;
BEGIN
    IF coalesce(social.rol_usuario(p_registrada_por), '') NOT IN ('verificador', 'admin') THEN
        RAISE EXCEPTION 'sin_permiso: solo un verificador o un administrador registra declaraciones';
    END IF;
    INSERT INTO social.declaracion (figura_id, texto, dicha_el, tipo, url_fuente, estado_promesa, registrada_por)
    VALUES (p_figura_id, p_texto, p_dicha_el, p_tipo, p_url_fuente,
            CASE WHEN p_tipo = 'promesa' THEN 'pendiente' END, p_registrada_por)
    RETURNING id INTO p_declaracion_id;

    FOREACH v_etiqueta IN ARRAY coalesce(p_etiquetas, '{}') LOOP
        v_etiqueta := lower(ltrim(trim(v_etiqueta), '#'));
        INSERT INTO social.etiqueta (nombre) VALUES (v_etiqueta) ON CONFLICT (nombre) DO NOTHING;
        INSERT INTO social.declaracion_etiqueta (declaracion_id, etiqueta_id)
        SELECT p_declaracion_id, e.id FROM social.etiqueta e WHERE e.nombre = v_etiqueta
        ON CONFLICT DO NOTHING;
    END LOOP;
END;
$$;

--
-- Name: registrar_intento_acceso(text, text, boolean); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.registrar_intento_acceso(IN p_correo text, IN p_origen text, IN p_exito boolean)
    LANGUAGE sql
    AS $$
    INSERT INTO social.intento_acceso (correo, origen, exito) VALUES (lower(trim(p_correo)), p_origen, p_exito);
$$;

--
-- Name: registrar_tendencias(timestamp with time zone, timestamp with time zone, jsonb); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_insertadas int;
BEGIN
    INSERT INTO social.tendencia (ventana_inicio, ventana_fin, etiqueta_id, total_publicaciones, total_autores,
                                  diversidad, puntaje, posicion)
    SELECT p_ventana_inicio, p_ventana_fin, e.id, (f->>'total_publicaciones')::int, (f->>'total_autores')::int,
           (f->>'diversidad')::numeric, (f->>'puntaje')::numeric, (f->>'posicion')::smallint
    FROM jsonb_array_elements(p_filas) AS f
    JOIN social.etiqueta e ON e.nombre = f->>'etiqueta';
    GET DIAGNOSTICS v_insertadas = ROW_COUNT;
    IF v_insertadas <> jsonb_array_length(p_filas) THEN
        RAISE EXCEPTION 'etiqueta_desconocida: alguna fila de la ventana no corresponde a una etiqueta existente';
    END IF;
END;
$$;

--
-- Name: registrar_usuario(text, text, text, text, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.registrar_usuario(IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid)
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO social.usuario (nombre_usuario, nombre_visible, correo, clave_hash)
    VALUES (p_nombre_usuario, p_nombre_visible, p_correo, p_clave_hash)
    RETURNING id INTO p_usuario_id;
END;
$$;

--
-- Name: resolver_propuesta_figura(uuid, uuid, boolean, text, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.resolver_propuesta_figura(IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    p social.propuesta_figura;
BEGIN
    IF NOT social.puede_gestionar_figuras(p_actor) THEN
        RAISE EXCEPTION 'sin_permiso: solo verificadores y administradores revisan propuestas';
    END IF;
    SELECT * INTO p FROM social.propuesta_figura WHERE id = p_propuesta_id AND estado = 'pendiente' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'propuesta_no_pendiente: la propuesta no existe o ya fue resuelta';
    END IF;
    IF p_aceptar THEN
        CALL social.crear_figura(p_actor, p.nombre_completo, p.cargo, p.url_fuente, NULL, NULL, NULL, NULL, p_figura_id);
    ELSIF length(trim(coalesce(p_motivo, ''))) < 5 THEN
        RAISE EXCEPTION 'motivo_requerido: rechazar una propuesta exige un motivo';
    END IF;
    UPDATE social.propuesta_figura
    SET estado = CASE WHEN p_aceptar THEN 'aceptada' ELSE 'rechazada' END,
        resuelta_por = p_actor, resuelta_en = now(), motivo = nullif(trim(p_motivo), ''), figura_id = p_figura_id
    WHERE id = p_propuesta_id;
END;
$$;

--
-- Name: resolver_solicitud(uuid, uuid, boolean, text); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.resolver_solicitud(IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
DECLARE
    s social.solicitud_ingreso;
BEGIN
    SELECT * INTO s FROM social.solicitud_ingreso WHERE id = p_solicitud_id AND estado = 'pendiente' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'solicitud_no_pendiente: la solicitud no existe o ya fue resuelta';
    END IF;
    IF NOT coalesce(social.puede(s.comunidad_id, p_actor, 'gestionar_integrantes'), false) THEN
        RAISE EXCEPTION 'sin_permiso: solo quien gestiona integrantes resuelve solicitudes';
    END IF;
    UPDATE social.solicitud_ingreso
    SET estado = CASE WHEN p_aceptar THEN 'aceptada' ELSE 'rechazada' END,
        resuelta_por = p_actor, resuelta_en = now(), motivo = nullif(trim(p_motivo), '')
    WHERE id = p_solicitud_id;
    IF p_aceptar AND social.rol_usuario(s.usuario_id) IS NOT NULL THEN
        INSERT INTO social.integrante (comunidad_id, usuario_id) VALUES (s.comunidad_id, s.usuario_id) ON CONFLICT DO NOTHING;
    END IF;
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, afectado_id, motivo)
    VALUES (s.comunidad_id, p_actor, CASE WHEN p_aceptar THEN 'solicitud_aceptada' ELSE 'solicitud_rechazada' END,
            s.usuario_id, nullif(trim(p_motivo), ''));
END;
$$;

--
-- Name: retirar_publicacion(uuid, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.retirar_publicacion(IN p_publicacion_id uuid, IN p_actor_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_autor     uuid;
    v_comunidad uuid;
BEGIN
    SELECT autor_id, comunidad_id INTO v_autor, v_comunidad FROM social.publicacion
    WHERE id = p_publicacion_id AND estado = 'visible' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'publicacion_no_visible: la publicación no existe o ya fue retirada';
    END IF;
    IF p_actor_id = v_autor THEN
        UPDATE social.publicacion SET estado = 'retirada_por_autor', fijada_en = NULL WHERE id = p_publicacion_id;
    ELSIF social.rol_usuario(p_actor_id) = 'admin'
          OR (v_comunidad IS NOT NULL AND coalesce(social.puede(v_comunidad, p_actor_id, 'moderar'), false)) THEN
        UPDATE social.publicacion SET estado = 'retirada_por_moderacion', fijada_en = NULL WHERE id = p_publicacion_id;
        IF v_comunidad IS NOT NULL THEN
            INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, publicacion_id, afectado_id)
            VALUES (v_comunidad, p_actor_id, 'publicacion_retirada', p_publicacion_id, v_autor);
        END IF;
    ELSE
        RAISE EXCEPTION 'sin_permiso: solo el autor, un administrador o quien modera la comunidad pueden retirarla';
    END IF;
END;
$$;

--
-- Name: salir_de_comunidad(uuid, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.salir_de_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid)
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
    DELETE FROM social.integrante WHERE comunidad_id = p_comunidad_id AND usuario_id = p_usuario;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'no_integrante: no perteneces a esta comunidad';
    END IF;
    UPDATE social.solicitud_ingreso SET estado = 'retirada', resuelta_en = now()
    WHERE comunidad_id = p_comunidad_id AND usuario_id = p_usuario AND estado = 'pendiente';
    INSERT INTO social.bitacora_comunidad (comunidad_id, actor_id, accion, afectado_id) VALUES (p_comunidad_id, p_usuario, 'salida', p_usuario);
END;
$$;

--
-- Name: seguir(uuid, uuid); Type: PROCEDURE; Schema: social; Owner: -
--

CREATE PROCEDURE social.seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF social.rol_usuario(p_seguidor_id) IS NULL OR social.rol_usuario(p_seguido_id) IS NULL THEN
        RAISE EXCEPTION 'usuario_inactivo: las dos cuentas deben existir y estar activas';
    END IF;
    -- Seguir dos veces no es un error ni crea un segundo evento.
    INSERT INTO social.seguimiento (seguidor_id, seguido_id) VALUES (p_seguidor_id, p_seguido_id)
    ON CONFLICT DO NOTHING;
END;
$$;

--
-- Name: configurar_medio(text, text, text, text, boolean); Type: PROCEDURE; Schema: temas; Owner: -
--

CREATE PROCEDURE temas.configurar_medio(IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean)
    LANGUAGE sql
    AS $$
    INSERT INTO temas.medio (nombre, url_sitio, canal, url_canal, habilitado)
    VALUES (p_nombre, p_url_sitio, p_canal, p_url_canal, p_habilitado)
    ON CONFLICT (nombre) DO UPDATE SET url_sitio = EXCLUDED.url_sitio, canal = EXCLUDED.canal,
                                       url_canal = EXCLUDED.url_canal, habilitado = EXCLUDED.habilitado;
$$;

--
-- Name: marcar_entregados(text, bigint[]); Type: PROCEDURE; Schema: temas; Owner: -
--

CREATE PROCEDURE temas.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[])
    LANGUAGE sql
    AS $$
    INSERT INTO temas.entrega_evento (evento_id, consumidor)
    SELECT unnest(p_eventos), p_consumidor
    ON CONFLICT DO NOTHING;
$$;

--
-- Name: registrar_articulos(uuid, jsonb, integer); Type: PROCEDURE; Schema: temas; Owner: -
--

CREATE PROCEDURE temas.registrar_articulos(IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM 1 FROM temas.medio WHERE id = p_medio_id AND habilitado;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'medio_no_habilitado: el medio % no existe o no está habilitado', p_medio_id;
    END IF;
    INSERT INTO temas.articulo (medio_id, url, titulo, resumen, texto, publicado_en)
    SELECT p_medio_id, a->>'url', a->>'titulo', a->>'resumen', a->>'texto', (a->>'publicado_en')::timestamptz
    FROM jsonb_array_elements(p_articulos) AS a
    ON CONFLICT (url) DO NOTHING;
    GET DIAGNOSTICS p_nuevos = ROW_COUNT;
END;
$$;

--
-- Name: registrar_declaraciones(uuid, uuid, jsonb, integer); Type: PROCEDURE; Schema: temas; Owner: -
--

CREATE PROCEDURE temas.registrar_declaraciones(IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO temas.declaracion_reportada (articulo_id, actor, figura_id, texto_citado, trabajo_ia_id)
    SELECT p_articulo_id, d->>'actor', temas.buscar_figura(d->>'actor'), d->>'texto_citado', p_trabajo_ia_id
    FROM jsonb_array_elements(p_declaraciones) AS d
    ON CONFLICT (articulo_id, texto_citado) DO NOTHING;
    GET DIAGNOSTICS p_guardadas = ROW_COUNT;
END;
$$;

--
-- Name: registrar_imagen_tema(uuid, text, jsonb); Type: PROCEDURE; Schema: temas; Owner: -
--

CREATE PROCEDURE temas.registrar_imagen_tema(IN p_tema_id uuid, IN p_version text, IN p_datos jsonb)
    LANGUAGE sql
    AS $$
    INSERT INTO temas.imagen_tema (tema_id, version, consulta, proveedor_id, url, autor, url_autor, url_foto, color)
    VALUES (p_tema_id, p_version, p_datos->>'consulta', p_datos->>'proveedor_id', p_datos->>'url', p_datos->>'autor',
            p_datos->>'url_autor', p_datos->>'url_foto', p_datos->>'color')
    ON CONFLICT (tema_id, version) DO NOTHING;
$$;

--
-- Name: registrar_temas(timestamp with time zone, timestamp with time zone, uuid, jsonb, integer); Type: PROCEDURE; Schema: temas; Owner: -
--

CREATE PROCEDURE temas.registrar_temas(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_grupo  record;
    v_tema   uuid;
BEGIN
    CREATE TEMP TABLE grupo_articulo ON COMMIT DROP AS
    SELECT g.n AS grupo, g.valor->>'titulo' AS titulo, lower(g.valor->>'etiqueta') AS etiqueta,
           (art.id)::uuid AS articulo_id
    FROM jsonb_array_elements(p_grupos) WITH ORDINALITY AS g(valor, n)
    CROSS JOIN LATERAL jsonb_array_elements_text(g.valor->'articulos') AS art(id);

    -- Cada artículo debe existir, estar en la ventana y pertenecer a un solo grupo.
    IF EXISTS (SELECT 1 FROM grupo_articulo ga LEFT JOIN temas.articulo a ON a.id = ga.articulo_id
               WHERE a.id IS NULL OR a.publicado_en < p_ventana_inicio OR a.publicado_en >= p_ventana_fin) THEN
        RAISE EXCEPTION 'articulo_fuera_de_ventana: un grupo incluye un artículo que no existe o no es de la ventana';
    END IF;
    IF EXISTS (SELECT articulo_id FROM grupo_articulo GROUP BY articulo_id HAVING count(DISTINCT grupo) > 1) THEN
        RAISE EXCEPTION 'articulo_repetido: un artículo aparece en más de un grupo';
    END IF;

    p_guardados := 0;
    FOR v_grupo IN
        SELECT ga.grupo, min(ga.titulo) AS titulo, min(ga.etiqueta) AS etiqueta,
               count(DISTINCT ga.articulo_id) AS total_articulos, count(DISTINCT a.medio_id) AS total_medios
        FROM grupo_articulo ga JOIN temas.articulo a ON a.id = ga.articulo_id
        GROUP BY ga.grupo
        HAVING count(DISTINCT a.medio_id) >= 3
        ORDER BY count(DISTINCT a.medio_id) DESC, count(DISTINCT ga.articulo_id) DESC, min(ga.titulo)
        LIMIT 7
    LOOP
        p_guardados := p_guardados + 1;
        INSERT INTO temas.tema (ventana_inicio, ventana_fin, titulo, etiqueta, total_articulos, total_medios,
                                posicion, trabajo_ia_id)
        VALUES (p_ventana_inicio, p_ventana_fin, v_grupo.titulo, v_grupo.etiqueta, v_grupo.total_articulos,
                v_grupo.total_medios, p_guardados, p_trabajo_ia_id)
        RETURNING id INTO v_tema;
        INSERT INTO temas.tema_articulo (tema_id, articulo_id)
        SELECT DISTINCT v_tema, articulo_id FROM grupo_articulo WHERE grupo = v_grupo.grupo;
    END LOOP;
    DROP TABLE grupo_articulo;
END;
$$;

--
-- Name: marcar_entregados(text, bigint[]); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[])
    LANGUAGE sql
    AS $$
    INSERT INTO verificacion.entrega_evento (evento_id, consumidor)
    SELECT unnest(p_eventos), p_consumidor
    ON CONFLICT DO NOTHING;
$$;

--
-- Name: registrar_afirmaciones(text, uuid, uuid, jsonb, integer); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_afirmaciones(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO verificacion.afirmacion (
        publicacion_id, declaracion_id, declaracion_reportada_id, posicion, texto_citado, codigo_indicador,
        variante, periodo_desde, periodo_hasta, territorio, valor_dicho, unidad_dicha, comparacion,
        confianza_extraccion, trabajo_ia_id)
    SELECT CASE WHEN p_origen_tipo = 'publicacion' THEN p_origen_id END,
           CASE WHEN p_origen_tipo = 'declaracion' THEN p_origen_id END,
           CASE WHEN p_origen_tipo = 'declaracion_reportada' THEN p_origen_id END,
           n, f->>'texto_citado', f->>'codigo_indicador', f->>'variante', f->>'periodo_desde', f->>'periodo_hasta',
           f->>'territorio', (f->>'valor_dicho')::numeric, f->>'unidad_dicha', f->>'comparacion',
           (f->>'confianza')::numeric, p_trabajo_ia_id
    FROM jsonb_array_elements(p_afirmaciones) WITH ORDINALITY AS x(f, n);
    GET DIAGNOSTICS p_guardadas = ROW_COUNT;
    CALL verificacion.registrar_procesamiento(p_origen_tipo, p_origen_id,
        CASE WHEN p_guardadas > 0 THEN 'con_afirmaciones' ELSE 'sin_afirmaciones' END);
END;
$$;

--
-- Name: registrar_afirmaciones_consenso(text, uuid, uuid, uuid, jsonb, jsonb, integer, text); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_afirmaciones_consenso(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    a jsonb := coalesce(p_lectura_a, '[]');
    b jsonb := coalesce(p_lectura_b, '[]');
    usadas_b int[] := '{}';
    filas jsonb := '[]';      -- cada elemento: {"f": afirmación, "consenso": coinciden|difieren}
    f jsonb;
    g jsonb;
    j int;
    encontrada int;
    coinciden int := 0;
BEGIN
    -- 1. Cada afirmación de la lectura A busca su pareja idéntica en B.
    FOR f IN SELECT x FROM jsonb_array_elements(a) AS x LOOP
        encontrada := NULL;
        FOR j IN 0 .. jsonb_array_length(b) - 1 LOOP
            IF NOT j = ANY (usadas_b)
               AND verificacion.clave_afirmacion(b->j) = verificacion.clave_afirmacion(f) THEN
                encontrada := j;
                EXIT;
            END IF;
        END LOOP;
        IF encontrada IS NOT NULL THEN
            usadas_b := usadas_b || encontrada;
            filas := filas || jsonb_build_array(jsonb_build_object('f', f, 'consenso', 'coinciden', 'origen', 'a'));
            coinciden := coinciden + 1;
        ELSE
            filas := filas || jsonb_build_array(jsonb_build_object('f', f, 'consenso', 'difieren', 'origen', 'a'));
        END IF;
    END LOOP;
    -- 2. Lo que solo leyó B va a revisión, salvo que sea la MISMA afirmación que A ya dejó en revisión
    --    (mismo indicador y misma cifra, o mismo indicador, periodo, variante y comparación con otra cifra).
    FOR j IN 0 .. jsonb_array_length(b) - 1 LOOP
        IF j = ANY (usadas_b) THEN
            CONTINUE;
        END IF;
        g := b->j;
        IF NOT EXISTS (
            SELECT 1 FROM jsonb_array_elements(filas) AS r
            WHERE r->>'consenso' = 'difieren' AND r->>'origen' = 'a'   -- solo contra lo que dejó la lectura A
              AND r->'f'->>'codigo_indicador' IS NOT DISTINCT FROM g->>'codigo_indicador'
              AND (trim_scale((r->'f'->>'valor_dicho')::numeric) = trim_scale((g->>'valor_dicho')::numeric)
                   OR (r->'f'->>'periodo_hasta' IS NOT DISTINCT FROM g->>'periodo_hasta'
                       AND r->'f'->>'variante' IS NOT DISTINCT FROM g->>'variante'
                       AND coalesce(r->'f'->>'comparacion', 'nivel') = coalesce(g->>'comparacion', 'nivel')))) THEN
            filas := filas || jsonb_build_array(jsonb_build_object('f', g, 'consenso', 'difieren', 'origen', 'b'));
        END IF;
    END LOOP;

    p_consenso := CASE WHEN jsonb_array_length(filas) = 0 OR coinciden = jsonb_array_length(filas) THEN 'coinciden'
                       WHEN coinciden = 0 THEN 'difieren' ELSE 'parcial' END;

    INSERT INTO verificacion.afirmacion (
        publicacion_id, declaracion_id, declaracion_reportada_id, fragmento_enlace_id, posicion, texto_citado, codigo_indicador,
        variante, periodo_desde, periodo_hasta, territorio, valor_dicho, unidad_dicha, comparacion, direccion,
        confianza_extraccion, trabajo_ia_id, trabajo_ia_2_id, consenso, estado)
    SELECT CASE WHEN p_origen_tipo = 'publicacion' THEN p_origen_id END,
           CASE WHEN p_origen_tipo = 'declaracion' THEN p_origen_id END,
           CASE WHEN p_origen_tipo = 'declaracion_reportada' THEN p_origen_id END,
           CASE WHEN p_origen_tipo = 'fragmento_enlace' THEN p_origen_id END,
           n, r->'f'->>'texto_citado', r->'f'->>'codigo_indicador', r->'f'->>'variante', r->'f'->>'periodo_desde',
           r->'f'->>'periodo_hasta', r->'f'->>'territorio', (r->'f'->>'valor_dicho')::numeric, r->'f'->>'unidad_dicha',
           r->'f'->>'comparacion', r->'f'->>'direccion', coalesce((r->'f'->>'confianza')::numeric, 0),
           p_trabajo_a, p_trabajo_b, r->>'consenso',
           CASE WHEN r->>'consenso' = 'coinciden' THEN 'extraida' ELSE 'requiere_revision' END
    FROM jsonb_array_elements(filas) WITH ORDINALITY AS x(r, n);
    GET DIAGNOSTICS p_guardadas = ROW_COUNT;

    CALL verificacion.registrar_procesamiento(p_origen_tipo, p_origen_id,
        CASE WHEN p_guardadas > 0 THEN 'con_afirmaciones' ELSE 'sin_afirmaciones' END);
END;
$$;

--
-- Name: registrar_consulta_externa(uuid, jsonb); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_consulta_externa(IN p_afirmacion_id uuid, IN p_resultados jsonb)
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO verificacion.consulta_externa (afirmacion_id, total)
    VALUES (p_afirmacion_id, least(jsonb_array_length(coalesce(p_resultados, '[]')), 3))
    ON CONFLICT (afirmacion_id) DO NOTHING;
    IF NOT FOUND THEN
        RETURN;
    END IF;
    INSERT INTO verificacion.verificacion_externa (afirmacion_id, posicion, medio, titulo, url, publicada_en)
    SELECT p_afirmacion_id, n, r->>'medio', r->>'titulo', r->>'url', (r->>'publicada_en')::date
    FROM jsonb_array_elements(coalesce(p_resultados, '[]')) WITH ORDINALITY AS x(r, n)
    WHERE n <= 3;
END;
$$;

--
-- Name: registrar_enlace(uuid, text, jsonb, date, text, text[], uuid, boolean); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_enlace(IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_dominio text := lower(substring(p_url FROM '^https?://([^/:?#]+)'));
    v_recientes int;
    v_fragmentos text[];
    i int;
BEGIN
    -- Serializa las peticiones de una misma persona: el límite no se salta con pedidos simultáneos.
    PERFORM pg_advisory_xact_lock(hashtext('enlace:' || p_usuario::text));

    -- Mismo contenido (y misma URL, o ambos pegados) en los últimos 30 días: se devuelve ese análisis.
    SELECT id INTO p_enlace_id FROM verificacion.enlace
    WHERE huella = p_huella AND url IS NOT DISTINCT FROM p_url AND creado_en > now() - interval '30 days'
    ORDER BY creado_en LIMIT 1;
    IF p_enlace_id IS NOT NULL THEN
        p_reutilizado := true;
        RETURN;
    END IF;
    p_reutilizado := false;

    SELECT count(*) INTO v_recientes FROM verificacion.enlace
    WHERE solicitado_por = p_usuario AND creado_en > now() - interval '1 hour';
    IF v_recientes >= 10 THEN
        RAISE EXCEPTION 'limite_enlaces: máximo 10 análisis por hora' USING ERRCODE = 'P0001';
    END IF;

    -- Filtro previo de enlaces en la base (0026), sin duplicados y en el orden del texto; como máximo 20 fragmentos.
    SELECT array_agg(f ORDER BY n) INTO v_fragmentos FROM (
        SELECT f, min(n) AS n FROM unnest(coalesce(p_candidatos, '{}')) WITH ORDINALITY AS c(f, n)
        WHERE length(trim(f)) BETWEEN 5 AND 600 AND verificacion.fragmento_verificable(f)
        GROUP BY f ORDER BY min(n) LIMIT 20) AS x;

    INSERT INTO verificacion.enlace (url, dominio, titulo, sitio, autor_declarado, publicado_declarado,
                                     fecha_referencia, huella, solicitado_por, estado)
    VALUES (p_url, v_dominio, left(p_metadatos->>'titulo', 300), left(p_metadatos->>'sitio', 120),
            left(p_metadatos->>'autor', 200), left(p_metadatos->>'publicado', 40), p_fecha_referencia, p_huella,
            p_usuario, CASE WHEN cardinality(v_fragmentos) > 0 THEN 'con_cifras' ELSE 'sin_cifras' END)
    RETURNING id INTO p_enlace_id;

    FOR i IN 1 .. coalesce(cardinality(v_fragmentos), 0) LOOP
        WITH nuevo AS (
            INSERT INTO verificacion.fragmento_enlace (enlace_id, posicion, texto)
            VALUES (p_enlace_id, i, trim(v_fragmentos[i])) RETURNING id)
        -- Cada fragmento entra a la cola de verificación por el outbox, en la misma transacción.
        INSERT INTO verificacion.evento_salida (tipo_entidad, entidad_id, tipo_evento, datos)
        SELECT 'fragmento_enlace', id::text, 'fragmento_enlace_creado',
               jsonb_build_object('id', id, 'enlace', p_enlace_id, 'creado_en', p_fecha_referencia)
        FROM nuevo;
    END LOOP;
END;
$$;

--
-- Name: registrar_procesamiento(text, uuid, text); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_procesamiento(IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text)
    LANGUAGE sql
    AS $$
    INSERT INTO verificacion.procesamiento (origen_tipo, origen_id, resultado)
    VALUES (p_origen_tipo, p_origen_id, p_resultado)
    ON CONFLICT (origen_tipo, origen_id) DO UPDATE SET resultado = EXCLUDED.resultado, procesado_en = now();
$$;

--
-- Name: registrar_revision(uuid, uuid, text, text); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_revision(IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_afirmacion uuid;
BEGIN
    SELECT afirmacion_id INTO v_afirmacion FROM verificacion.verificacion WHERE id = p_verificacion_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'verificacion_inexistente: la verificación % no existe', p_verificacion_id;
    END IF;
    PERFORM 1 FROM verificacion.afirmacion WHERE id = v_afirmacion FOR UPDATE;
    INSERT INTO verificacion.revision_humana (verificacion_id, revisor_id, decision, motivo)
    VALUES (p_verificacion_id, p_revisor_id, p_decision, p_motivo);
    IF p_decision = 'corregida' THEN
        UPDATE verificacion.afirmacion SET estado = 'requiere_revision' WHERE id = v_afirmacion;
    END IF;
END;
$$;

--
-- Name: registrar_verificacion(uuid, text, text, text, boolean, text, jsonb, jsonb, uuid); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_version smallint;
BEGIN
    -- Bloquear la afirmación: dos verificaciones simultáneas no toman el mismo número de versión.
    PERFORM 1 FROM verificacion.afirmacion WHERE id = p_afirmacion_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'afirmacion_inexistente: la afirmación % no existe', p_afirmacion_id;
    END IF;

    SELECT coalesce(max(version), 0) + 1 INTO v_version
    FROM verificacion.verificacion WHERE afirmacion_id = p_afirmacion_id;

    INSERT INTO verificacion.verificacion (afirmacion_id, version, codigo_serie, conclusion, explicacion,
                                           explicacion_validada, version_motor)
    VALUES (p_afirmacion_id, v_version, p_codigo_serie, p_conclusion, p_explicacion,
            p_explicacion_validada, p_version_motor)
    RETURNING id INTO p_verificacion_id;

    INSERT INTO verificacion.evidencia (verificacion_id, observacion_id, rol)
    SELECT p_verificacion_id, (e->>'observacion_id')::uuid, e->>'rol'
    FROM jsonb_array_elements(coalesce(p_evidencias, '[]')) AS e;

    INSERT INTO verificacion.resultado_prueba (verificacion_id, codigo_prueba, resultado, detalle)
    SELECT p_verificacion_id, r->>'codigo', r->>'resultado', r->>'detalle'
    FROM jsonb_array_elements(coalesce(p_pruebas, '[]')) AS r;

    UPDATE verificacion.afirmacion
    SET estado = CASE WHEN p_conclusion = 'sin_dato_comparable' THEN 'no_verificable' ELSE 'verificada' END
    WHERE id = p_afirmacion_id;
END;
$$;

--
-- Name: registrar_verificacion(uuid, text, text, text, boolean, text, jsonb, jsonb, text, uuid); Type: PROCEDURE; Schema: verificacion; Owner: -
--

CREATE PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_version smallint;
BEGIN
    PERFORM 1 FROM verificacion.afirmacion WHERE id = p_afirmacion_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'afirmacion_inexistente: la afirmación % no existe', p_afirmacion_id;
    END IF;

    SELECT coalesce(max(version), 0) + 1 INTO v_version
    FROM verificacion.verificacion WHERE afirmacion_id = p_afirmacion_id;

    INSERT INTO verificacion.verificacion (afirmacion_id, version, codigo_serie, conclusion, explicacion,
                                           explicacion_validada, version_motor, motivo_sin_dato)
    VALUES (p_afirmacion_id, v_version, p_codigo_serie, p_conclusion, p_explicacion,
            p_explicacion_validada, p_version_motor, p_motivo_sin_dato)
    RETURNING id INTO p_verificacion_id;

    INSERT INTO verificacion.evidencia (verificacion_id, observacion_id, rol)
    SELECT p_verificacion_id, (e->>'observacion_id')::uuid, e->>'rol'
    FROM jsonb_array_elements(coalesce(p_evidencias, '[]')) AS e;

    INSERT INTO verificacion.resultado_prueba (verificacion_id, codigo_prueba, resultado, detalle)
    SELECT p_verificacion_id, r->>'codigo', r->>'resultado', r->>'detalle'
    FROM jsonb_array_elements(coalesce(p_pruebas, '[]')) AS r;

    UPDATE verificacion.afirmacion
    SET estado = CASE WHEN p_conclusion = 'sin_dato_comparable' THEN 'no_verificable' ELSE 'verificada' END
    WHERE id = p_afirmacion_id;
END;
$$;
