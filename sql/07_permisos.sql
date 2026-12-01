-- 07_permisos.sql · Permisos (GRANT/REVOKE) de cada rol de servicio
-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py (2026-11-30).
-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'
-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.

--
-- Name: SCHEMA ia; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA ia TO svc_verificacion;
GRANT USAGE ON SCHEMA ia TO svc_ia;
GRANT USAGE ON SCHEMA ia TO svc_temas;

--
-- Name: SCHEMA oficial; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA oficial TO svc_oficial;
GRANT USAGE ON SCHEMA oficial TO svc_verificacion;

--
-- Name: SCHEMA social; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA social TO svc_social;
GRANT USAGE ON SCHEMA social TO svc_verificacion;
GRANT USAGE ON SCHEMA social TO svc_temas;
GRANT USAGE ON SCHEMA social TO svc_grafo;
GRANT USAGE ON SCHEMA social TO svc_oficial;

--
-- Name: SCHEMA temas; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA temas TO svc_verificacion;
GRANT USAGE ON SCHEMA temas TO svc_temas;

--
-- Name: SCHEMA util; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA util TO svc_oficial;
GRANT USAGE ON SCHEMA util TO svc_social;
GRANT USAGE ON SCHEMA util TO svc_verificacion;
GRANT USAGE ON SCHEMA util TO svc_ia;
GRANT USAGE ON SCHEMA util TO svc_temas;
GRANT USAGE ON SCHEMA util TO svc_grafo;

--
-- Name: SCHEMA verificacion; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA verificacion TO svc_social;
GRANT USAGE ON SCHEMA verificacion TO svc_verificacion;
GRANT USAGE ON SCHEMA verificacion TO svc_grafo;

--
-- Name: FUNCTION avisar_trabajo(); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.avisar_trabajo() FROM PUBLIC;
GRANT ALL ON FUNCTION ia.avisar_trabajo() TO svc_ia;

--
-- Name: FUNCTION calcular_huella(); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.calcular_huella() FROM PUBLIC;
GRANT ALL ON FUNCTION ia.calcular_huella() TO svc_ia;

--
-- Name: PROCEDURE configurar_credencial(IN p_alias text, IN p_proveedor text, IN p_habilitada boolean); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON PROCEDURE ia.configurar_credencial(IN p_alias text, IN p_proveedor text, IN p_habilitada boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE ia.configurar_credencial(IN p_alias text, IN p_proveedor text, IN p_habilitada boolean) TO svc_ia;

--
-- Name: FUNCTION elegir_credencial(p_proveedor text); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.elegir_credencial(p_proveedor text) FROM PUBLIC;
GRANT ALL ON FUNCTION ia.elegir_credencial(p_proveedor text) TO svc_ia;

--
-- Name: PROCEDURE encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON PROCEDURE ia.encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE ia.encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean) TO svc_verificacion;
GRANT ALL ON PROCEDURE ia.encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean) TO svc_temas;
GRANT ALL ON PROCEDURE ia.encolar_trabajo(IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean) TO svc_ia;

--
-- Name: FUNCTION estado_cola(); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.estado_cola() FROM PUBLIC;
GRANT ALL ON FUNCTION ia.estado_cola() TO svc_ia;

--
-- Name: FUNCTION primer_proveedor_habilitado(p_preferidos text[]); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.primer_proveedor_habilitado(p_preferidos text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION ia.primer_proveedor_habilitado(p_preferidos text[]) TO svc_verificacion;
GRANT ALL ON FUNCTION ia.primer_proveedor_habilitado(p_preferidos text[]) TO svc_ia;

--
-- Name: FUNCTION prioridad_trabajo(p_tipo text); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.prioridad_trabajo(p_tipo text) FROM PUBLIC;
GRANT ALL ON FUNCTION ia.prioridad_trabajo(p_tipo text) TO svc_ia;

--
-- Name: PROCEDURE registrar_intento(IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON PROCEDURE ia.registrar_intento(IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone) FROM PUBLIC;
GRANT ALL ON PROCEDURE ia.registrar_intento(IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone) TO svc_ia;

--
-- Name: FUNCTION resultado_trabajo(p_trabajo_id uuid); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.resultado_trabajo(p_trabajo_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION ia.resultado_trabajo(p_trabajo_id uuid) TO svc_verificacion;
GRANT ALL ON FUNCTION ia.resultado_trabajo(p_trabajo_id uuid) TO svc_ia;
GRANT ALL ON FUNCTION ia.resultado_trabajo(p_trabajo_id uuid) TO svc_temas;

--
-- Name: TABLE trabajo; Type: ACL; Schema: ia; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE ia.trabajo TO svc_ia;

--
-- Name: FUNCTION tomar_trabajo(p_tipos text[], p_proveedores text[]); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.tomar_trabajo(p_tipos text[], p_proveedores text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION ia.tomar_trabajo(p_tipos text[], p_proveedores text[]) TO svc_ia;

--
-- Name: FUNCTION trabajo_cambios_permitidos(); Type: ACL; Schema: ia; Owner: -
--

REVOKE ALL ON FUNCTION ia.trabajo_cambios_permitidos() FROM PUBLIC;
GRANT ALL ON FUNCTION ia.trabajo_cambios_permitidos() TO svc_ia;

--
-- Name: FUNCTION alerta_cambio_con_evento(); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.alerta_cambio_con_evento() FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.alerta_cambio_con_evento() TO svc_oficial;

--
-- Name: FUNCTION alerta_solo_cambia_estado(); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.alerta_solo_cambia_estado() FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.alerta_solo_cambia_estado() TO svc_oficial;

--
-- Name: FUNCTION alertas_abiertas(p_codigo_serie text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.alertas_abiertas(p_codigo_serie text) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.alertas_abiertas(p_codigo_serie text) TO svc_oficial;

--
-- Name: PROCEDURE cerrar_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON PROCEDURE oficial.cerrar_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE oficial.cerrar_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text) TO svc_oficial;

--
-- Name: FUNCTION detalle_observaciones(p_ids uuid[]); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.detalle_observaciones(p_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.detalle_observaciones(p_ids uuid[]) TO svc_verificacion;
GRANT ALL ON FUNCTION oficial.detalle_observaciones(p_ids uuid[]) TO svc_oficial;

--
-- Name: FUNCTION esta_aceptada(p_observacion_id uuid); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.esta_aceptada(p_observacion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.esta_aceptada(p_observacion_id uuid) TO svc_oficial;
GRANT ALL ON FUNCTION oficial.esta_aceptada(p_observacion_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION notas_en(p_codigo_serie text, p_periodo text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.notas_en(p_codigo_serie text, p_periodo text) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.notas_en(p_codigo_serie text, p_periodo text) TO svc_verificacion;
GRANT ALL ON FUNCTION oficial.notas_en(p_codigo_serie text, p_periodo text) TO svc_oficial;

--
-- Name: FUNCTION observacion_en(p_codigo_serie text, p_periodo text, p_territorio text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.observacion_en(p_codigo_serie text, p_periodo text, p_territorio text) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.observacion_en(p_codigo_serie text, p_periodo text, p_territorio text) TO svc_oficial;
GRANT ALL ON FUNCTION oficial.observacion_en(p_codigo_serie text, p_periodo text, p_territorio text) TO svc_verificacion;

--
-- Name: FUNCTION observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text) TO svc_oficial;
GRANT ALL ON FUNCTION oficial.observaciones_vigentes(p_codigo_serie text, p_desde text, p_hasta text) TO svc_verificacion;

--
-- Name: PROCEDURE reabrir_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON PROCEDURE oficial.reabrir_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE oficial.reabrir_alerta(IN p_alerta_id uuid, IN p_actor text, IN p_motivo text) TO svc_oficial;

--
-- Name: FUNCTION serie_aprobada(p_codigo text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.serie_aprobada(p_codigo text) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.serie_aprobada(p_codigo text) TO svc_oficial;
GRANT ALL ON FUNCTION oficial.serie_aprobada(p_codigo text) TO svc_verificacion;

--
-- Name: FUNCTION series_candidatas(p_indicador text, p_variante text); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.series_candidatas(p_indicador text, p_variante text) FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.series_candidatas(p_indicador text, p_variante text) TO svc_verificacion;
GRANT ALL ON FUNCTION oficial.series_candidatas(p_indicador text, p_variante text) TO svc_oficial;

--
-- Name: FUNCTION series_publicas(); Type: ACL; Schema: oficial; Owner: -
--

REVOKE ALL ON FUNCTION oficial.series_publicas() FROM PUBLIC;
GRANT ALL ON FUNCTION oficial.series_publicas() TO svc_oficial;

--
-- Name: FUNCTION _cambiar_rol(p_actor uuid, p_usuario uuid, p_rol text, p_motivo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social._cambiar_rol(p_actor uuid, p_usuario uuid, p_rol text, p_motivo text) FROM PUBLIC;

--
-- Name: FUNCTION acceso_bloqueado(p_correo text, p_origen text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.acceso_bloqueado(p_correo text, p_origen text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.acceso_bloqueado(p_correo text, p_origen text) TO svc_social;

--
-- Name: PROCEDURE actualizar_perfil(IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.actualizar_perfil(IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.actualizar_perfil(IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text) TO svc_social;

--
-- Name: PROCEDURE asignar_papel(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.asignar_papel(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.asignar_papel(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text) TO svc_social;

--
-- Name: PROCEDURE asignar_rol(IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.asignar_rol(IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.asignar_rol(IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text) TO svc_social;

--
-- Name: PROCEDURE asignar_rol_consola(IN p_usuario uuid, IN p_rol text, IN p_motivo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.asignar_rol_consola(IN p_usuario uuid, IN p_rol text, IN p_motivo text) FROM PUBLIC;

--
-- Name: FUNCTION avisar_evento(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.avisar_evento() FROM PUBLIC;
GRANT ALL ON FUNCTION social.avisar_evento() TO svc_social;

--
-- Name: FUNCTION buscar_usuarios(p_texto text, p_yo uuid, p_limite integer); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.buscar_usuarios(p_texto text, p_yo uuid, p_limite integer) FROM PUBLIC;
GRANT ALL ON FUNCTION social.buscar_usuarios(p_texto text, p_yo uuid, p_limite integer) TO svc_social;

--
-- Name: PROCEDURE cambiar_clave(IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.cambiar_clave(IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.cambiar_clave(IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer) TO svc_social;

--
-- Name: PROCEDURE cambiar_correo(IN p_usuario_id uuid, IN p_correo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.cambiar_correo(IN p_usuario_id uuid, IN p_correo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.cambiar_correo(IN p_usuario_id uuid, IN p_correo text) TO svc_social;

--
-- Name: PROCEDURE cerrar_sesion(IN p_jti uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.cerrar_sesion(IN p_jti uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.cerrar_sesion(IN p_jti uuid) TO svc_social;

--
-- Name: FUNCTION comunidad_de_publicacion_fija(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.comunidad_de_publicacion_fija() FROM PUBLIC;
GRANT ALL ON FUNCTION social.comunidad_de_publicacion_fija() TO svc_social;

--
-- Name: PROCEDURE configurar_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.configurar_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.configurar_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text) TO svc_social;

--
-- Name: FUNCTION conservar_administrador(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.conservar_administrador() FROM PUBLIC;
GRANT ALL ON FUNCTION social.conservar_administrador() TO svc_social;

--
-- Name: FUNCTION conservar_un_admin(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.conservar_un_admin() FROM PUBLIC;
GRANT ALL ON FUNCTION social.conservar_un_admin() TO svc_social;

--
-- Name: FUNCTION contar_integrantes(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.contar_integrantes() FROM PUBLIC;
GRANT ALL ON FUNCTION social.contar_integrantes() TO svc_social;

--
-- Name: FUNCTION contenido_tendencia(p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.contenido_tendencia(p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION social.contenido_tendencia(p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone) TO svc_social;

--
-- Name: PROCEDURE crear_comunidad(IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.crear_comunidad(IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.crear_comunidad(IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid) TO svc_social;

--
-- Name: PROCEDURE crear_figura(IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.crear_figura(IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.crear_figura(IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid) TO svc_social;

--
-- Name: FUNCTION declaracion_cambios_permitidos(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.declaracion_cambios_permitidos() FROM PUBLIC;
GRANT ALL ON FUNCTION social.declaracion_cambios_permitidos() TO svc_social;

--
-- Name: FUNCTION declaracion_existe(p_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.declaracion_existe(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.declaracion_existe(p_id uuid) TO svc_social;
GRANT ALL ON FUNCTION social.declaracion_existe(p_id uuid) TO svc_verificacion;

--
-- Name: PROCEDURE dejar_de_seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.dejar_de_seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.dejar_de_seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid) TO svc_social;

--
-- Name: FUNCTION desactivada_es_final(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.desactivada_es_final() FROM PUBLIC;
GRANT ALL ON FUNCTION social.desactivada_es_final() TO svc_social;

--
-- Name: PROCEDURE desactivar_cuenta(IN p_usuario_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.desactivar_cuenta(IN p_usuario_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.desactivar_cuenta(IN p_usuario_id uuid) TO svc_social;

--
-- Name: PROCEDURE editar_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.editar_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.editar_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text) TO svc_social;

--
-- Name: FUNCTION emitir_evento(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.emitir_evento() FROM PUBLIC;
GRANT ALL ON FUNCTION social.emitir_evento() TO svc_social;

--
-- Name: FUNCTION emitir_evento_comunidad(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.emitir_evento_comunidad() FROM PUBLIC;
GRANT ALL ON FUNCTION social.emitir_evento_comunidad() TO svc_social;

--
-- Name: FUNCTION emitir_perfil_actualizado(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.emitir_perfil_actualizado() FROM PUBLIC;
GRANT ALL ON FUNCTION social.emitir_perfil_actualizado() TO svc_social;

--
-- Name: PROCEDURE entrar_a_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.entrar_a_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.entrar_a_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text) TO svc_social;

--
-- Name: FUNCTION estadisticas_usuario(p_usuario_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.estadisticas_usuario(p_usuario_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.estadisticas_usuario(p_usuario_id uuid) TO svc_social;

--
-- Name: TABLE evento_salida; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.evento_salida TO svc_social;
GRANT SELECT ON TABLE social.evento_salida TO svc_verificacion;
GRANT SELECT ON TABLE social.evento_salida TO svc_grafo;

--
-- Name: FUNCTION eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) FROM PUBLIC;
GRANT ALL ON FUNCTION social.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_social;
GRANT ALL ON FUNCTION social.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_verificacion;
GRANT ALL ON FUNCTION social.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_grafo;

--
-- Name: PROCEDURE expulsar_de_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.expulsar_de_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.expulsar_de_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text) TO svc_social;

--
-- Name: FUNCTION extraer_etiquetas(p_texto text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.extraer_etiquetas(p_texto text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.extraer_etiquetas(p_texto text) TO svc_social;

--
-- Name: FUNCTION extraer_menciones(p_texto text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.extraer_menciones(p_texto text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.extraer_menciones(p_texto text) TO svc_social;

--
-- Name: FUNCTION figura_existe(p_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.figura_existe(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.figura_existe(p_id uuid) TO svc_social;
GRANT ALL ON FUNCTION social.figura_existe(p_id uuid) TO svc_temas;

--
-- Name: FUNCTION figuras_parecidas(p_nombre text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.figuras_parecidas(p_nombre text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.figuras_parecidas(p_nombre text) TO svc_social;

--
-- Name: PROCEDURE fijar_foto(IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.fijar_foto(IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.fijar_foto(IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text) TO svc_social;

--
-- Name: PROCEDURE fijar_foto_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.fijar_foto_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.fijar_foto_figura(IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text) TO svc_social;

--
-- Name: PROCEDURE fijar_imagen_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.fijar_imagen_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.fijar_imagen_comunidad(IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text) TO svc_social;

--
-- Name: PROCEDURE fijar_publicacion(IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.fijar_publicacion(IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.fijar_publicacion(IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean) TO svc_social;

--
-- Name: FUNCTION hilo(p_publicacion_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.hilo(p_publicacion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.hilo(p_publicacion_id uuid) TO svc_social;

--
-- Name: PROCEDURE iniciar_sesion(IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.iniciar_sesion(IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.iniciar_sesion(IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone) TO svc_social;

--
-- Name: PROCEDURE marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_social;
GRANT ALL ON PROCEDURE social.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_verificacion;
GRANT ALL ON PROCEDURE social.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_grafo;

--
-- Name: FUNCTION mi_papel(p_comunidad_id uuid, p_usuario_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.mi_papel(p_comunidad_id uuid, p_usuario_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.mi_papel(p_comunidad_id uuid, p_usuario_id uuid) TO svc_social;

--
-- Name: FUNCTION nombre_usuario_disponible(p_nombre text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.nombre_usuario_disponible(p_nombre text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.nombre_usuario_disponible(p_nombre text) TO svc_social;

--
-- Name: PROCEDURE proponer_figura(IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.proponer_figura(IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.proponer_figura(IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid) TO svc_social;

--
-- Name: FUNCTION publicacion_cambios_permitidos(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.publicacion_cambios_permitidos() FROM PUBLIC;
GRANT ALL ON FUNCTION social.publicacion_cambios_permitidos() TO svc_social;

--
-- Name: FUNCTION publicacion_contadores(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.publicacion_contadores() FROM PUBLIC;
GRANT ALL ON FUNCTION social.publicacion_contadores() TO svc_social;

--
-- Name: FUNCTION publicacion_en_comunidad(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.publicacion_en_comunidad() FROM PUBLIC;
GRANT ALL ON FUNCTION social.publicacion_en_comunidad() TO svc_social;

--
-- Name: FUNCTION publicacion_existe(p_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.publicacion_existe(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.publicacion_existe(p_id uuid) TO svc_social;
GRANT ALL ON FUNCTION social.publicacion_existe(p_id uuid) TO svc_verificacion;

--
-- Name: PROCEDURE publicar(IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.publicar(IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.publicar(IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid) TO svc_social;

--
-- Name: PROCEDURE publicar_en_comunidad(IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.publicar_en_comunidad(IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.publicar_en_comunidad(IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid) TO svc_social;

--
-- Name: FUNCTION puede(p_comunidad_id uuid, p_usuario_id uuid, p_accion text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.puede(p_comunidad_id uuid, p_usuario_id uuid, p_accion text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.puede(p_comunidad_id uuid, p_usuario_id uuid, p_accion text) TO svc_social;

--
-- Name: FUNCTION puede_gestionar_figuras(p_usuario uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.puede_gestionar_figuras(p_usuario uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.puede_gestionar_figuras(p_usuario uuid) TO svc_social;

--
-- Name: FUNCTION puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid) TO svc_verificacion;
GRANT ALL ON FUNCTION social.puede_ver_publicacion(p_publicacion_id uuid, p_usuario_id uuid) TO svc_social;

--
-- Name: PROCEDURE quitar_reaccion(IN p_publicacion_id uuid, IN p_usuario_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.quitar_reaccion(IN p_publicacion_id uuid, IN p_usuario_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.quitar_reaccion(IN p_publicacion_id uuid, IN p_usuario_id uuid) TO svc_social;

--
-- Name: FUNCTION reaccion_contadores(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.reaccion_contadores() FROM PUBLIC;
GRANT ALL ON FUNCTION social.reaccion_contadores() TO svc_social;

--
-- Name: PROCEDURE reaccionar(IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.reaccionar(IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.reaccionar(IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text) TO svc_social;

--
-- Name: PROCEDURE registrar_declaracion(IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.registrar_declaracion(IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.registrar_declaracion(IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid) TO svc_social;

--
-- Name: PROCEDURE registrar_intento_acceso(IN p_correo text, IN p_origen text, IN p_exito boolean); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.registrar_intento_acceso(IN p_correo text, IN p_origen text, IN p_exito boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.registrar_intento_acceso(IN p_correo text, IN p_origen text, IN p_exito boolean) TO svc_social;

--
-- Name: PROCEDURE registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb) TO svc_social;
GRANT ALL ON PROCEDURE social.registrar_tendencias(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb) TO svc_grafo;

--
-- Name: PROCEDURE registrar_usuario(IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.registrar_usuario(IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.registrar_usuario(IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid) TO svc_social;

--
-- Name: FUNCTION resolver_nombre(p_nombre text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.resolver_nombre(p_nombre text) FROM PUBLIC;
GRANT ALL ON FUNCTION social.resolver_nombre(p_nombre text) TO svc_social;

--
-- Name: PROCEDURE resolver_propuesta_figura(IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.resolver_propuesta_figura(IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.resolver_propuesta_figura(IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid) TO svc_social;

--
-- Name: PROCEDURE resolver_solicitud(IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.resolver_solicitud(IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.resolver_solicitud(IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text) TO svc_social;

--
-- Name: PROCEDURE retirar_publicacion(IN p_publicacion_id uuid, IN p_actor_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.retirar_publicacion(IN p_publicacion_id uuid, IN p_actor_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.retirar_publicacion(IN p_publicacion_id uuid, IN p_actor_id uuid) TO svc_social;

--
-- Name: FUNCTION rol_solo_por_procedimiento(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.rol_solo_por_procedimiento() FROM PUBLIC;
GRANT ALL ON FUNCTION social.rol_solo_por_procedimiento() TO svc_social;

--
-- Name: FUNCTION rol_usuario(p_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.rol_usuario(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.rol_usuario(p_id uuid) TO svc_social;
GRANT ALL ON FUNCTION social.rol_usuario(p_id uuid) TO svc_verificacion;

--
-- Name: PROCEDURE salir_de_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.salir_de_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.salir_de_comunidad(IN p_usuario uuid, IN p_comunidad_id uuid) TO svc_social;

--
-- Name: PROCEDURE seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON PROCEDURE social.seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE social.seguir(IN p_seguidor_id uuid, IN p_seguido_id uuid) TO svc_social;

--
-- Name: FUNCTION sesion_activa(p_jti uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.sesion_activa(p_jti uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.sesion_activa(p_jti uuid) TO svc_social;
GRANT ALL ON FUNCTION social.sesion_activa(p_jti uuid) TO svc_verificacion;
GRANT ALL ON FUNCTION social.sesion_activa(p_jti uuid) TO svc_temas;
GRANT ALL ON FUNCTION social.sesion_activa(p_jti uuid) TO svc_oficial;
GRANT ALL ON FUNCTION social.sesion_activa(p_jti uuid) TO svc_grafo;

--
-- Name: FUNCTION sesion_solo_se_revoca(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.sesion_solo_se_revoca() FROM PUBLIC;
GRANT ALL ON FUNCTION social.sesion_solo_se_revoca() TO svc_social;

--
-- Name: FUNCTION tendencias_basicas(p_desde timestamp with time zone, p_hasta timestamp with time zone); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.tendencias_basicas(p_desde timestamp with time zone, p_hasta timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION social.tendencias_basicas(p_desde timestamp with time zone, p_hasta timestamp with time zone) TO svc_social;

--
-- Name: FUNCTION texto_para_verificar(p_tipo text, p_id uuid); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.texto_para_verificar(p_tipo text, p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION social.texto_para_verificar(p_tipo text, p_id uuid) TO svc_social;
GRANT ALL ON FUNCTION social.texto_para_verificar(p_tipo text, p_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION usuario_normalizar(); Type: ACL; Schema: social; Owner: -
--

REVOKE ALL ON FUNCTION social.usuario_normalizar() FROM PUBLIC;
GRANT ALL ON FUNCTION social.usuario_normalizar() TO svc_social;

--
-- Name: FUNCTION actividad_tema(p_tema_id uuid, p_tramos integer); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.actividad_tema(p_tema_id uuid, p_tramos integer) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.actividad_tema(p_tema_id uuid, p_tramos integer) TO svc_temas;

--
-- Name: FUNCTION articulos_ventana(p_desde timestamp with time zone, p_hasta timestamp with time zone); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.articulos_ventana(p_desde timestamp with time zone, p_hasta timestamp with time zone) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.articulos_ventana(p_desde timestamp with time zone, p_hasta timestamp with time zone) TO svc_temas;

--
-- Name: FUNCTION avisar_evento(); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.avisar_evento() FROM PUBLIC;
GRANT ALL ON FUNCTION temas.avisar_evento() TO svc_temas;

--
-- Name: FUNCTION buscar_figura(p_actor text); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.buscar_figura(p_actor text) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.buscar_figura(p_actor text) TO svc_temas;

--
-- Name: FUNCTION calcular_huella(); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.calcular_huella() FROM PUBLIC;
GRANT ALL ON FUNCTION temas.calcular_huella() TO svc_temas;

--
-- Name: FUNCTION cobertura_tema(p_tema_id uuid); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.cobertura_tema(p_tema_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.cobertura_tema(p_tema_id uuid) TO svc_temas;

--
-- Name: PROCEDURE configurar_medio(IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON PROCEDURE temas.configurar_medio(IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE temas.configurar_medio(IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean) TO svc_temas;

--
-- Name: FUNCTION declaracion_existe(p_id uuid); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.declaracion_existe(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.declaracion_existe(p_id uuid) TO svc_verificacion;
GRANT ALL ON FUNCTION temas.declaracion_existe(p_id uuid) TO svc_temas;

--
-- Name: FUNCTION emitir_declaracion(); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.emitir_declaracion() FROM PUBLIC;
GRANT ALL ON FUNCTION temas.emitir_declaracion() TO svc_temas;

--
-- Name: TABLE evento_salida; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT ON TABLE temas.evento_salida TO svc_verificacion;
GRANT SELECT,INSERT,UPDATE ON TABLE temas.evento_salida TO svc_temas;

--
-- Name: FUNCTION eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_verificacion;
GRANT ALL ON FUNCTION temas.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_temas;

--
-- Name: FUNCTION imagen_vigente(p_tema_id uuid); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.imagen_vigente(p_tema_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.imagen_vigente(p_tema_id uuid) TO svc_temas;

--
-- Name: PROCEDURE marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON PROCEDURE temas.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) FROM PUBLIC;
GRANT ALL ON PROCEDURE temas.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_verificacion;
GRANT ALL ON PROCEDURE temas.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_temas;

--
-- Name: FUNCTION pagina_tema(p_tema_id uuid); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.pagina_tema(p_tema_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.pagina_tema(p_tema_id uuid) TO svc_temas;

--
-- Name: PROCEDURE registrar_articulos(IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON PROCEDURE temas.registrar_articulos(IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE temas.registrar_articulos(IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer) TO svc_temas;

--
-- Name: PROCEDURE registrar_declaraciones(IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON PROCEDURE temas.registrar_declaraciones(IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE temas.registrar_declaraciones(IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer) TO svc_temas;

--
-- Name: PROCEDURE registrar_imagen_tema(IN p_tema_id uuid, IN p_version text, IN p_datos jsonb); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON PROCEDURE temas.registrar_imagen_tema(IN p_tema_id uuid, IN p_version text, IN p_datos jsonb) FROM PUBLIC;
GRANT ALL ON PROCEDURE temas.registrar_imagen_tema(IN p_tema_id uuid, IN p_version text, IN p_datos jsonb) TO svc_temas;

--
-- Name: PROCEDURE registrar_temas(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON PROCEDURE temas.registrar_temas(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE temas.registrar_temas(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer) TO svc_temas;

--
-- Name: FUNCTION temas_actuales(); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.temas_actuales() FROM PUBLIC;
GRANT ALL ON FUNCTION temas.temas_actuales() TO svc_temas;

--
-- Name: FUNCTION temas_sin_imagen(p_version text); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.temas_sin_imagen(p_version text) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.temas_sin_imagen(p_version text) TO svc_temas;

--
-- Name: FUNCTION texto_para_verificar(p_declaracion_id uuid); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.texto_para_verificar(p_declaracion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION temas.texto_para_verificar(p_declaracion_id uuid) TO svc_verificacion;
GRANT ALL ON FUNCTION temas.texto_para_verificar(p_declaracion_id uuid) TO svc_temas;

--
-- Name: FUNCTION validar_declaracion(); Type: ACL; Schema: temas; Owner: -
--

REVOKE ALL ON FUNCTION temas.validar_declaracion() FROM PUBLIC;
GRANT ALL ON FUNCTION temas.validar_declaracion() TO svc_temas;

--
-- Name: FUNCTION nombre_comparable(p_nombre text); Type: ACL; Schema: util; Owner: -
--

GRANT ALL ON FUNCTION util.nombre_comparable(p_nombre text) TO svc_social;
GRANT ALL ON FUNCTION util.nombre_comparable(p_nombre text) TO svc_temas;

--
-- Name: FUNCTION texto_plano(p_texto text); Type: ACL; Schema: util; Owner: -
--

GRANT ALL ON FUNCTION util.texto_plano(p_texto text) TO svc_social;
GRANT ALL ON FUNCTION util.texto_plano(p_texto text) TO svc_verificacion;
GRANT ALL ON FUNCTION util.texto_plano(p_texto text) TO svc_grafo;

--
-- Name: FUNCTION afirmacion_cambios_permitidos(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.afirmacion_cambios_permitidos() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.afirmacion_cambios_permitidos() TO svc_verificacion;

--
-- Name: FUNCTION afirmacion_destino_existe(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.afirmacion_destino_existe() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.afirmacion_destino_existe() TO svc_verificacion;

--
-- Name: FUNCTION afirmaciones_sin_guia(p_version text, p_limite integer); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.afirmaciones_sin_guia(p_version text, p_limite integer) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.afirmaciones_sin_guia(p_version text, p_limite integer) TO svc_verificacion;

--
-- Name: FUNCTION avisar_evento(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.avisar_evento() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.avisar_evento() TO svc_verificacion;

--
-- Name: FUNCTION cifras_permitidas(p_verificacion_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.cifras_permitidas(p_verificacion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.cifras_permitidas(p_verificacion_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION clave_afirmacion(f jsonb); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.clave_afirmacion(f jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.clave_afirmacion(f jsonb) TO svc_verificacion;

--
-- Name: FUNCTION emitir_verificacion(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.emitir_verificacion() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.emitir_verificacion() TO svc_verificacion;

--
-- Name: FUNCTION estado_enlace(p_enlace_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.estado_enlace(p_enlace_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.estado_enlace(p_enlace_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION estado_publicacion(p_publicacion_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.estado_publicacion(p_publicacion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.estado_publicacion(p_publicacion_id uuid) TO svc_social;
GRANT ALL ON FUNCTION verificacion.estado_publicacion(p_publicacion_id uuid) TO svc_verificacion;

--
-- Name: TABLE evento_salida; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.evento_salida TO svc_verificacion;
GRANT SELECT ON TABLE verificacion.evento_salida TO svc_grafo;

--
-- Name: FUNCTION eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_verificacion;
GRANT ALL ON FUNCTION verificacion.eventos_pendientes(p_consumidor text, p_tipos text[], p_limite integer) TO svc_grafo;

--
-- Name: FUNCTION evidencia_observacion_aceptada(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.evidencia_observacion_aceptada() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.evidencia_observacion_aceptada() TO svc_verificacion;

--
-- Name: FUNCTION explicacion_cifras_respaldadas(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.explicacion_cifras_respaldadas() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.explicacion_cifras_respaldadas() TO svc_verificacion;

--
-- Name: FUNCTION fragmento_verificable(p_texto text); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.fragmento_verificable(p_texto text) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.fragmento_verificable(p_texto text) TO svc_verificacion;

--
-- Name: FUNCTION guia_de(p_afirmacion_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.guia_de(p_afirmacion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.guia_de(p_afirmacion_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION lecturas_coinciden(p_a jsonb, p_b jsonb); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.lecturas_coinciden(p_a jsonb, p_b jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.lecturas_coinciden(p_a jsonb, p_b jsonb) TO svc_verificacion;

--
-- Name: PROCEDURE marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_verificacion;
GRANT ALL ON PROCEDURE verificacion.marcar_entregados(IN p_consumidor text, IN p_eventos bigint[]) TO svc_grafo;

--
-- Name: FUNCTION normalizar_lectura(p_lectura jsonb); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.normalizar_lectura(p_lectura jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.normalizar_lectura(p_lectura jsonb) TO svc_verificacion;

--
-- Name: FUNCTION refrescar_conclusiones(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.refrescar_conclusiones() FROM PUBLIC;

--
-- Name: PROCEDURE registrar_afirmaciones(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_afirmaciones(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_afirmaciones(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_afirmaciones_consenso(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_afirmaciones_consenso(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_afirmaciones_consenso(IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_consulta_externa(IN p_afirmacion_id uuid, IN p_resultados jsonb); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_consulta_externa(IN p_afirmacion_id uuid, IN p_resultados jsonb) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_consulta_externa(IN p_afirmacion_id uuid, IN p_resultados jsonb) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_enlace(IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_enlace(IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_enlace(IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_procesamiento(IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_procesamiento(IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_procesamiento(IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_revision(IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_revision(IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_revision(IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid) TO svc_verificacion;

--
-- Name: PROCEDURE registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid) FROM PUBLIC;
GRANT ALL ON PROCEDURE verificacion.registrar_verificacion(IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION requiere_extraccion(p_texto text); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.requiere_extraccion(p_texto text) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.requiere_extraccion(p_texto text) TO svc_verificacion;

--
-- Name: FUNCTION resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]) TO svc_social;
GRANT ALL ON FUNCTION verificacion.resumen_conclusiones(p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]) TO svc_verificacion;

--
-- Name: FUNCTION revision_por_verificador(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.revision_por_verificador() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.revision_por_verificador() TO svc_verificacion;

--
-- Name: FUNCTION texto_fragmento(p_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.texto_fragmento(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.texto_fragmento(p_id uuid) TO svc_verificacion;

--
-- Name: FUNCTION verificacion_serie_existe(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.verificacion_serie_existe() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.verificacion_serie_existe() TO svc_verificacion;

--
-- Name: FUNCTION verificacion_tiene_evidencia(); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.verificacion_tiene_evidencia() FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.verificacion_tiene_evidencia() TO svc_verificacion;

--
-- Name: TABLE verificacion; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.verificacion TO svc_verificacion;

--
-- Name: FUNCTION verificacion_vigente(p_afirmacion_id uuid); Type: ACL; Schema: verificacion; Owner: -
--

REVOKE ALL ON FUNCTION verificacion.verificacion_vigente(p_afirmacion_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION verificacion.verificacion_vigente(p_afirmacion_id uuid) TO svc_verificacion;

--
-- Name: TABLE credencial; Type: ACL; Schema: ia; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE ia.credencial TO svc_ia;

--
-- Name: TABLE intento; Type: ACL; Schema: ia; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE ia.intento TO svc_ia;

--
-- Name: TABLE alerta; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE oficial.alerta TO svc_oficial;

--
-- Name: TABLE aprobacion_serie; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.aprobacion_serie TO svc_oficial;

--
-- Name: TABLE archivo_evidencia; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.archivo_evidencia TO svc_oficial;

--
-- Name: TABLE archivo_original; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.archivo_original TO svc_oficial;

--
-- Name: TABLE brecha_contexto; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE oficial.brecha_contexto TO svc_oficial;

--
-- Name: TABLE comparacion_contraste; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.comparacion_contraste TO svc_oficial;

--
-- Name: TABLE consulta_fuente; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT ON TABLE oficial.consulta_fuente TO svc_oficial;

--
-- Name: TABLE descarga; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.descarga TO svc_oficial;

--
-- Name: TABLE diferencia_version; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE oficial.diferencia_version TO svc_oficial;

--
-- Name: TABLE evento_alerta; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.evento_alerta TO svc_oficial;

--
-- Name: TABLE fuente; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE oficial.fuente TO svc_oficial;

--
-- Name: TABLE indicador; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE oficial.indicador TO svc_oficial;

--
-- Name: TABLE nota_serie; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE oficial.nota_serie TO svc_oficial;

--
-- Name: TABLE observacion; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT ON TABLE oficial.observacion TO svc_oficial;

--
-- Name: SEQUENCE observacion_secuencia_seq; Type: ACL; Schema: oficial; Owner: -
--

GRANT USAGE ON SEQUENCE oficial.observacion_secuencia_seq TO svc_oficial;

--
-- Name: TABLE serie; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE oficial.serie TO svc_oficial;

--
-- Name: TABLE ultimo_dato_serie; Type: ACL; Schema: oficial; Owner: -
--

GRANT SELECT ON TABLE oficial.ultimo_dato_serie TO svc_oficial;

--
-- Name: TABLE comunidad; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.comunidad TO svc_social;

--
-- Name: TABLE publicacion; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.publicacion TO svc_social;

--
-- Name: TABLE actividad_comunidad; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT ON TABLE social.actividad_comunidad TO svc_social;

--
-- Name: TABLE bitacora_comunidad; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT ON TABLE social.bitacora_comunidad TO svc_social;

--
-- Name: SEQUENCE bitacora_comunidad_id_seq; Type: ACL; Schema: social; Owner: -
--

GRANT USAGE ON SEQUENCE social.bitacora_comunidad_id_seq TO svc_social;

--
-- Name: TABLE bitacora_figura; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT ON TABLE social.bitacora_figura TO svc_social;

--
-- Name: SEQUENCE bitacora_figura_id_seq; Type: ACL; Schema: social; Owner: -
--

GRANT USAGE ON SEQUENCE social.bitacora_figura_id_seq TO svc_social;

--
-- Name: TABLE cambio_rol; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT ON TABLE social.cambio_rol TO svc_social;

--
-- Name: TABLE declaracion; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.declaracion TO svc_social;

--
-- Name: TABLE declaracion_etiqueta; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.declaracion_etiqueta TO svc_social;

--
-- Name: TABLE entrega_evento; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.entrega_evento TO svc_social;
GRANT SELECT,INSERT ON TABLE social.entrega_evento TO svc_verificacion;
GRANT SELECT,INSERT ON TABLE social.entrega_evento TO svc_grafo;

--
-- Name: TABLE usuario; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.usuario TO svc_social;

--
-- Name: TABLE equipo; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT ON TABLE social.equipo TO svc_social;

--
-- Name: TABLE etiqueta; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.etiqueta TO svc_social;
GRANT SELECT ON TABLE social.etiqueta TO svc_grafo;

--
-- Name: SEQUENCE evento_salida_id_seq; Type: ACL; Schema: social; Owner: -
--

GRANT USAGE ON SEQUENCE social.evento_salida_id_seq TO svc_social;

--
-- Name: TABLE figura_publica; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.figura_publica TO svc_social;

--
-- Name: TABLE integrante; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.integrante TO svc_social;

--
-- Name: TABLE intento_acceso; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE social.intento_acceso TO svc_social;

--
-- Name: TABLE mencion_figura; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.mencion_figura TO svc_social;

--
-- Name: TABLE mencion_usuario; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.mencion_usuario TO svc_social;

--
-- Name: TABLE nombre_anterior; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.nombre_anterior TO svc_social;

--
-- Name: TABLE seguimiento; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.seguimiento TO svc_social;

--
-- Name: TABLE perfil_publico; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT ON TABLE social.perfil_publico TO svc_social;

--
-- Name: TABLE propuesta_figura; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE social.propuesta_figura TO svc_social;

--
-- Name: TABLE publicacion_etiqueta; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.publicacion_etiqueta TO svc_social;

--
-- Name: TABLE reaccion; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.reaccion TO svc_social;

--
-- Name: TABLE sesion; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE social.sesion TO svc_social;

--
-- Name: TABLE solicitud_ingreso; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.solicitud_ingreso TO svc_social;

--
-- Name: TABLE tendencia; Type: ACL; Schema: social; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE social.tendencia TO svc_social;
GRANT INSERT ON TABLE social.tendencia TO svc_grafo;

--
-- Name: TABLE articulo; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE temas.articulo TO svc_temas;

--
-- Name: TABLE medio; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE temas.medio TO svc_temas;

--
-- Name: TABLE tema; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE temas.tema TO svc_temas;

--
-- Name: TABLE tema_articulo; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE temas.tema_articulo TO svc_temas;

--
-- Name: TABLE cobertura_por_medio; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT ON TABLE temas.cobertura_por_medio TO svc_temas;

--
-- Name: TABLE declaracion_reportada; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE temas.declaracion_reportada TO svc_temas;

--
-- Name: TABLE entrega_evento; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT ON TABLE temas.entrega_evento TO svc_verificacion;
GRANT SELECT,INSERT,UPDATE ON TABLE temas.entrega_evento TO svc_temas;

--
-- Name: SEQUENCE evento_salida_id_seq; Type: ACL; Schema: temas; Owner: -
--

GRANT USAGE ON SEQUENCE temas.evento_salida_id_seq TO svc_temas;

--
-- Name: TABLE imagen_tema; Type: ACL; Schema: temas; Owner: -
--

GRANT SELECT,INSERT ON TABLE temas.imagen_tema TO svc_temas;

--
-- Name: TABLE afirmacion; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.afirmacion TO svc_verificacion;

--
-- Name: TABLE conclusiones_por_indicador; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT ON TABLE verificacion.conclusiones_por_indicador TO svc_verificacion;

--
-- Name: TABLE consejo; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT ON TABLE verificacion.consejo TO svc_verificacion;

--
-- Name: TABLE consulta_externa; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT ON TABLE verificacion.consulta_externa TO svc_verificacion;

--
-- Name: TABLE enlace; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT ON TABLE verificacion.enlace TO svc_verificacion;

--
-- Name: TABLE entrega_evento; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.entrega_evento TO svc_verificacion;
GRANT SELECT,INSERT ON TABLE verificacion.entrega_evento TO svc_grafo;

--
-- Name: SEQUENCE evento_salida_id_seq; Type: ACL; Schema: verificacion; Owner: -
--

GRANT USAGE ON SEQUENCE verificacion.evento_salida_id_seq TO svc_verificacion;

--
-- Name: TABLE evidencia; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.evidencia TO svc_verificacion;

--
-- Name: TABLE fragmento_enlace; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT ON TABLE verificacion.fragmento_enlace TO svc_verificacion;

--
-- Name: TABLE guia_redactada; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT ON TABLE verificacion.guia_redactada TO svc_verificacion;

--
-- Name: TABLE motivo_sin_dato; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT ON TABLE verificacion.motivo_sin_dato TO svc_verificacion;

--
-- Name: TABLE palabra_clave; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.palabra_clave TO svc_verificacion;

--
-- Name: TABLE procesamiento; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.procesamiento TO svc_verificacion;

--
-- Name: TABLE prompt_vigente; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT ON TABLE verificacion.prompt_vigente TO svc_verificacion;

--
-- Name: TABLE prueba_robustez; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.prueba_robustez TO svc_verificacion;

--
-- Name: TABLE resultado_prueba; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.resultado_prueba TO svc_verificacion;

--
-- Name: TABLE revision_humana; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT,UPDATE ON TABLE verificacion.revision_humana TO svc_verificacion;

--
-- Name: TABLE verificacion_externa; Type: ACL; Schema: verificacion; Owner: -
--

GRANT SELECT,INSERT ON TABLE verificacion.verificacion_externa TO svc_verificacion;


--
-- PostgreSQL database dump complete
--

\unrestrict bvWu2ybAb1aReIa4RHzR0Gqn2yRwbMYuoG5Nz8ti86jxamuu929C8WLXYhkLS5l
