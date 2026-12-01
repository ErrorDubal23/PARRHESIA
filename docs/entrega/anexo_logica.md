# Anexo · Lógica programable de la base

Generado por `scripts/entrega/generar_entrega.py` desde la base; no se edita a mano.

| Objeto | Cantidad |
|---|---|
| Funciones | 66 |
| Procedimientos almacenados | 55 |
| Vistas (una materializada) | 6 |
| Triggers | 104 |
| Funciones de trigger | 39 |

Las funciones de la extensión `pg_trgm` (búsqueda por parecido) no se cuentan: no son nuestras.

## Vistas

| Vista | Tipo | Lee de | Propósito |
|---|---|---|---|
| `oficial.ultimo_dato_serie` | vista | oficial.indicador, oficial.observacion, oficial.serie | Cada serie aprobada con su último periodo vigente y aceptado, y cuántos periodos tiene |
| `social.actividad_comunidad` | vista | social.comunidad, social.publicacion | Integrantes, publicaciones visibles y fecha de la última publicación de cada comunidad |
| `social.equipo` | vista | social.cambio_rol, social.usuario | Cuentas activas con rol de verificador o administrador |
| `social.perfil_publico` | vista | social.publicacion, social.seguimiento, social.usuario | Datos públicos de cada cuenta con seguidores, seguidos y publicaciones visibles (sin correo ni clave) |
| `temas.cobertura_por_medio` | vista | temas.articulo, temas.medio, temas.tema, temas.tema_articulo | Artículos de cada medio (en total y en la ventana actual), en cuántos temas actuales aparece y su último artículo |
| `verificacion.conclusiones_por_indicador` | materializada | verificacion.afirmacion, verificacion.verificacion | Cuántas cifras verificadas (versión vigente) quedaron en cada conclusión, por indicador. Se refresca tras cada verificación |

## Procedimientos almacenados

Todos corren en la transacción de quien los llama: si una validación falla, no queda nada a medias.

| Nombre | Parámetros | Propósito |
|---|---|---|
| `ia.configurar_credencial` | `IN p_alias text, IN p_proveedor text, IN p_habilitada boolean` | registra o habilita una cuenta del proveedor por alias (la llave secreta nunca entra a la base) |
| `ia.encolar_trabajo` | `IN p_tipo text, IN p_version_prompt text, IN p_entrada jsonb, IN p_proveedor text, INOUT p_trabajo_id uuid, INOUT p_desde_cache boolean` | Encola un trabajo, o devuelve el ya resuelto (caché), el ya fallido (definitivo) o el ya pendiente *(SECURITY DEFINER)* |
| `ia.registrar_intento` | `IN p_trabajo_id uuid, IN p_alias text, IN p_modelo text, IN p_resultado text, IN p_tokens_entrada integer, IN p_tokens_salida integer, IN p_error text, IN p_salida jsonb, IN p_esperar interval, IN p_iniciado_en timestamp with time zone` | Guarda un intento y mueve el trabajo y la cuenta según el resultado |
| `oficial.cerrar_alerta` | `IN p_alerta_id uuid, IN p_actor text, IN p_motivo text` | Cierra una alerta abierta y deja su evento con quién y por qué |
| `oficial.reabrir_alerta` | `IN p_alerta_id uuid, IN p_actor text, IN p_motivo text` | Reabre una alerta cerrada y deja su evento con quién y por qué |
| `social.actualizar_perfil` | `IN p_usuario_id uuid, IN p_nombre_visible text, IN p_nombre_usuario text, IN p_biografia text` | Cambia nombre visible, nombre de usuario y biografía de la propia cuenta |
| `social.asignar_papel` | `IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_papel text` | cambia el papel de un integrante, con bitácora |
| `social.asignar_rol` | `IN p_actor uuid, IN p_usuario uuid, IN p_rol text, IN p_motivo text` | Un administrador cambia el rol de una cuenta, con motivo en la bitácora *(SECURITY DEFINER)* |
| `social.asignar_rol_consola` | `IN p_usuario uuid, IN p_rol text, IN p_motivo text` | Cambio de rol desde la consola del dueño de la base (primer administrador, pruebas). Ningún servicio tiene permiso |
| `social.cambiar_clave` | `IN p_usuario_id uuid, IN p_clave_hash text, IN p_jti_actual uuid, INOUT p_cerradas integer` | Cambia la contraseña y cierra las otras sesiones |
| `social.cambiar_correo` | `IN p_usuario_id uuid, IN p_correo text` | Cambia el correo (la API exige antes la contraseña actual) |
| `social.cerrar_sesion` | `IN p_jti uuid` | revoca la sesión al salir |
| `social.configurar_comunidad` | `IN p_actor uuid, IN p_comunidad_id uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text` | cambia nombre, descripción, reglas o privacidad (solo administradores), con bitácora |
| `social.crear_comunidad` | `IN p_creador uuid, IN p_nombre text, IN p_descripcion text, IN p_reglas text, IN p_privacidad text, INOUT p_comunidad_id uuid` | crea la comunidad y hace administrador a quien la crea, en una transacción |
| `social.crear_figura` | `IN p_actor uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, INOUT p_figura_id uuid` | crea una figura pública con sus fuentes, con bitácora |
| `social.dejar_de_seguir` | `IN p_seguidor_id uuid, IN p_seguido_id uuid` | deja de seguir; deja el evento en el outbox |
| `social.desactivar_cuenta` | `IN p_usuario_id uuid` | Desactiva la propia cuenta y cierra todas sus sesiones |
| `social.editar_figura` | `IN p_actor uuid, IN p_figura_id uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente_cargo text, IN p_cargo_desde date, IN p_cargo_hasta date, IN p_partido text, IN p_url_fuente_partido text, IN p_estado text, IN p_motivo text` | edita una figura pública guardando antes y después en la bitácora |
| `social.entrar_a_comunidad` | `IN p_usuario uuid, IN p_comunidad_id uuid, IN p_mensaje text, INOUT p_resultado text` | entra a una pública o deja solicitud en una privada |
| `social.expulsar_de_comunidad` | `IN p_actor uuid, IN p_comunidad_id uuid, IN p_usuario uuid, IN p_motivo text` | un moderador o administrador expulsa a alguien, con motivo y bitácora |
| `social.fijar_foto` | `IN p_usuario_id uuid, IN p_foto text, INOUT p_anterior text` | Pone o quita (NULL) la foto; devuelve la anterior |
| `social.fijar_foto_figura` | `IN p_actor uuid, IN p_figura_id uuid, IN p_foto text, INOUT p_anterior text` | cambia la foto de una figura pública, con bitácora |
| `social.fijar_imagen_comunidad` | `IN p_actor uuid, IN p_comunidad_id uuid, IN p_imagen text, INOUT p_anterior text` | cambia la imagen de la comunidad, con bitácora |
| `social.fijar_publicacion` | `IN p_actor uuid, IN p_publicacion_id uuid, IN p_fijar boolean` | fija o suelta una publicación en su comunidad |
| `social.iniciar_sesion` | `IN p_usuario_id uuid, IN p_agente text, IN p_duracion interval, INOUT p_jti uuid, INOUT p_vence_en timestamp with time zone` | crea la sesión de una cuenta activa |
| `social.marcar_entregados` | `IN p_consumidor text, IN p_eventos bigint[]` | un consumidor (grafo o verificación) marca eventos del outbox como procesados |
| `social.proponer_figura` | `IN p_usuario uuid, IN p_nombre text, IN p_cargo text, IN p_url_fuente text, IN p_nota text, INOUT p_propuesta_id uuid` | cualquier persona propone una figura pública para revisión |
| `social.publicar` | `IN p_autor_id uuid, IN p_texto text, IN p_responde_a_id uuid, IN p_comparte_id uuid, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid` | Publica, responde o comparte, con etiquetas y menciones, en una sola transacción |
| `social.publicar_en_comunidad` | `IN p_autor uuid, IN p_comunidad_id uuid, IN p_texto text, IN p_figuras_ids uuid[], INOUT p_publicacion_id uuid` | publica dentro de una comunidad (llama a publicar) |
| `social.quitar_reaccion` | `IN p_publicacion_id uuid, IN p_usuario_id uuid` | quita la reacción; el contador baja por trigger |
| `social.reaccionar` | `IN p_publicacion_id uuid, IN p_usuario_id uuid, IN p_tipo text` | me gusta o útil sobre una publicación visible que la persona puede ver; una por persona |
| `social.registrar_declaracion` | `IN p_registrada_por uuid, IN p_figura_id uuid, IN p_texto text, IN p_dicha_el date, IN p_tipo text, IN p_url_fuente text, IN p_etiquetas text[], INOUT p_declaracion_id uuid` | Registra lo que dijo una figura pública, con su fuente y sus temas |
| `social.registrar_intento_acceso` | `IN p_correo text, IN p_origen text, IN p_exito boolean` | anota un intento de inicio de sesión y avisa si hay que pausar el acceso por fallos |
| `social.registrar_tendencias` | `IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_filas jsonb` | guarda las tendencias de una ventana calculadas en el grafo; valida mínimo de autores y diversidad |
| `social.registrar_usuario` | `IN p_nombre_usuario text, IN p_nombre_visible text, IN p_correo text, IN p_clave_hash text, INOUT p_usuario_id uuid` | Crea una cuenta; los duplicados los rechazan las restricciones únicas |
| `social.resolver_propuesta_figura` | `IN p_actor uuid, IN p_propuesta_id uuid, IN p_aceptar boolean, IN p_motivo text, INOUT p_figura_id uuid` | un verificador acepta o rechaza una propuesta de figura |
| `social.resolver_solicitud` | `IN p_actor uuid, IN p_solicitud_id uuid, IN p_aceptar boolean, IN p_motivo text` | acepta o rechaza una solicitud de ingreso, con bitácora |
| `social.retirar_publicacion` | `IN p_publicacion_id uuid, IN p_actor_id uuid` | Retira una publicación (no se borra: decisión 6) |
| `social.salir_de_comunidad` | `IN p_usuario uuid, IN p_comunidad_id uuid` | sale de la comunidad (el último administrador no puede) |
| `social.seguir` | `IN p_seguidor_id uuid, IN p_seguido_id uuid` | una persona empieza a seguir a otra (no a sí misma); deja el evento en el outbox |
| `temas.configurar_medio` | `IN p_nombre text, IN p_url_sitio text, IN p_canal text, IN p_url_canal text, IN p_habilitado boolean` | registra o actualiza un medio de noticias y su canal |
| `temas.marcar_entregados` | `IN p_consumidor text, IN p_eventos bigint[]` | un consumidor marca eventos del outbox de temas como procesados |
| `temas.registrar_articulos` | `IN p_medio_id uuid, IN p_articulos jsonb, INOUT p_nuevos integer` | Guarda los artículos nuevos de un medio, todos en una transacción |
| `temas.registrar_declaraciones` | `IN p_articulo_id uuid, IN p_trabajo_ia_id uuid, IN p_declaraciones jsonb, INOUT p_guardadas integer` | Guarda las declaraciones con cifras de un artículo; si una cita no es textual, no queda ninguna |
| `temas.registrar_imagen_tema` | `IN p_tema_id uuid, IN p_version text, IN p_datos jsonb` | Guarda la imagen (o la búsqueda sin resultado) de un tema para una versión de la búsqueda; idempotente |
| `temas.registrar_temas` | `IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_trabajo_ia_id uuid, IN p_grupos jsonb, INOUT p_guardados integer` | Guarda los temas de una ventana: la base cuenta medios, descarta y ordena; todo o nada |
| `verificacion.marcar_entregados` | `IN p_consumidor text, IN p_eventos bigint[]` | un consumidor marca eventos del outbox de verificación como procesados |
| `verificacion.registrar_afirmaciones` | `IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_ia_id uuid, IN p_afirmaciones jsonb, INOUT p_guardadas integer` | Guarda las afirmaciones extraídas de un texto y marca el texto como procesado |
| `verificacion.registrar_afirmaciones_consenso` | `IN p_origen_tipo text, IN p_origen_id uuid, IN p_trabajo_a uuid, IN p_trabajo_b uuid, IN p_lectura_a jsonb, IN p_lectura_b jsonb, INOUT p_guardadas integer, INOUT p_consenso text` | Decisión 33: consenso por afirmación; lo que coincide sigue al motor, lo demás va a revisión humana. Orígenes: publicación, declaración, declaración reportada y fragmento de enlace |
| `verificacion.registrar_consulta_externa` | `IN p_afirmacion_id uuid, IN p_resultados jsonb` | guarda las verificaciones de otros medios encontradas para una afirmación (sin su calificación) |
| `verificacion.registrar_enlace` | `IN p_usuario uuid, IN p_url text, IN p_metadatos jsonb, IN p_fecha_referencia date, IN p_huella text, IN p_candidatos text[], INOUT p_enlace_id uuid, INOUT p_reutilizado boolean` | Decisión 29: guarda metadatos declarados y fragmentos verificables (nunca el cuerpo); límite de 10 por hora; reutiliza análisis idénticos |
| `verificacion.registrar_procesamiento` | `IN p_origen_tipo text, IN p_origen_id uuid, IN p_resultado text` | anota el resultado de pasar un texto por el filtro previo y la extracción |
| `verificacion.registrar_revision` | `IN p_verificacion_id uuid, IN p_revisor_id uuid, IN p_decision text, IN p_motivo text` | un verificador confirma o corrige una verificación; si la corrige, la afirmación vuelve a requerir revisión |
| `verificacion.registrar_verificacion` | `IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, INOUT p_verificacion_id uuid` | Guarda la versión siguiente de la verificación de una afirmación, con evidencia y pruebas |
| `verificacion.registrar_verificacion` | `IN p_afirmacion_id uuid, IN p_codigo_serie text, IN p_conclusion text, IN p_explicacion text, IN p_explicacion_validada boolean, IN p_version_motor text, IN p_evidencias jsonb, IN p_pruebas jsonb, IN p_motivo_sin_dato text, INOUT p_verificacion_id uuid` | Guarda la versión siguiente de la verificación, con evidencia, pruebas y el motivo si no hay dato comparable (0031) |

## Funciones

| Nombre | Parámetros | Devuelve | Propósito |
|---|---|---|---|
| `ia.elegir_credencial` | `p_proveedor text` | `text` | Cuenta disponible que lleva más tiempo sin usarse; nulo si todas están en pausa |
| `ia.estado_cola` | — | `TABLE(tipo text, estado text, total bigint)` | Resumen de la cola de IA: trabajos por tipo y estado |
| `ia.primer_proveedor_habilitado` | `p_preferidos text[]` | `text` | Primer proveedor de la lista con alguna cuenta habilitada; nulo si ninguno *(SECURITY DEFINER)* |
| `ia.prioridad_trabajo` | `p_tipo text` | `smallint` | Orden de atención de la cola: 0 lo que una persona espera, 1 temas del día, 2 lo que acompaña a una conclusión |
| `ia.resultado_trabajo` | `p_trabajo_id uuid` | `TABLE(estado text, salida jsonb)` | Estado y salida de un trabajo, para quien lo encoló *(SECURITY DEFINER)* |
| `ia.tomar_trabajo` | `p_tipos text[], p_proveedores text[]` | `SETOF ia.trabajo` | Toma el trabajo listo de mayor prioridad de un proveedor disponible, sin chocar con otros trabajadores (SKIP LOCKED) |
| `oficial.alertas_abiertas` | `p_codigo_serie text` | `TABLE(alerta_id uuid, periodo text, territorio text, tipo text, valor numeric, creado_en timestamp with time zone)` | Alertas abiertas de una serie, para mostrarlas junto a la cifra |
| `oficial.detalle_observaciones` | `p_ids uuid[]` | `TABLE(observacion_id uuid, codigo_serie text, nombre_serie text, fuente text, periodo text, territorio text, valor numeric, marcas text[])` | Serie, fuente, periodo y valor de unas observaciones (evidencia) *(SECURITY DEFINER)* |
| `oficial.esta_aceptada` | `p_observacion_id uuid` | `boolean` | Verdadero si la observación es la versión vigente de su periodo y está aceptada *(SECURITY DEFINER)* |
| `oficial.notas_en` | `p_codigo_serie text, p_periodo text` | `TABLE(clave_nota text, tipo text, estado text, contenido jsonb)` | Notas de una serie vigentes en un periodo *(SECURITY DEFINER)* |
| `oficial.observacion_en` | `p_codigo_serie text, p_periodo text, p_territorio text` | `TABLE(observacion_id uuid, periodo text, territorio text, valor numeric, marcas text[])` | El valor vigente de un periodo y territorio, o nada (y entonces no hay dato comparable) *(SECURITY DEFINER)* |
| `oficial.observaciones_vigentes` | `p_codigo_serie text, p_desde text, p_hasta text` | `TABLE(observacion_id uuid, periodo text, territorio text, valor numeric, marcas text[])` | Valor vigente y aceptado de cada periodo de una serie aprobada, entre dos periodos *(SECURITY DEFINER)* |
| `oficial.serie_aprobada` | `p_codigo text` | `boolean` | Verdadero si la serie existe y su ficha está aprobada *(SECURITY DEFINER)* |
| `oficial.series_candidatas` | `p_indicador text, p_variante text` | `TABLE(codigo text, nombre text, frecuencia text, fuente text, directa_del_productor boolean)` | Series aprobadas para un indicador y una variante; primero la que viene directa del productor *(SECURITY DEFINER)* |
| `oficial.series_publicas` | — | `TABLE(codigo text, otros_canales jsonb)` | Una serie por indicador, variante y territorio (la directa del productor primero) y los otros canales de la misma serie *(SECURITY DEFINER)* |
| `social.acceso_bloqueado` | `p_correo text, p_origen text` | `boolean` | Verdadero tras 5 fallos de un correo o 20 de un origen en 15 minutos |
| `social.buscar_usuarios` | `p_texto text, p_yo uuid, p_limite integer` | `TABLE(id uuid, nombre_usuario text, nombre_visible text, foto text, biografia text, seguidores bigint, lo_sigo boolean)` | Personas por nombre, solo cuentas activas y datos públicos |
| `social._cambiar_rol` | `p_actor uuid, p_usuario uuid, p_rol text, p_motivo text` | `void` | Cambio de rol con su registro; la usan solo los dos procedimientos |
| `social.contenido_tendencia` | `p_etiqueta text, p_desde timestamp with time zone, p_hasta timestamp with time zone` | `TABLE(tipo text, id uuid, fecha timestamp with time zone)` | Declaraciones y publicaciones de una etiqueta, para la página de la tendencia |
| `social.declaracion_existe` | `p_id uuid` | `boolean` | Si existe la declaración de una figura pública (SECURITY DEFINER, para verificación) *(SECURITY DEFINER)* |
| `social.estadisticas_usuario` | `p_usuario_id uuid` | `TABLE(seguidores bigint, seguidos bigint, publicaciones bigint)` | Seguidores, seguidos y publicaciones visibles de un usuario |
| `social.eventos_pendientes` | `p_consumidor text, p_tipos text[], p_limite integer` | `SETOF social.evento_salida` | Eventos del outbox que un consumidor aún no ha procesado |
| `social.extraer_etiquetas` | `p_texto text` | `text[]` | Las #etiquetas de un texto, en minúsculas y sin repetir (máximo 10) |
| `social.extraer_menciones` | `p_texto text` | `text[]` | Los @usuarios mencionados en un texto, en minúsculas y sin repetir (máximo 10) |
| `social.figura_existe` | `p_id uuid` | `boolean` | Si existe la figura pública (SECURITY DEFINER, para temas) *(SECURITY DEFINER)* |
| `social.figuras_parecidas` | `p_nombre text` | `TABLE(id uuid, nombre_completo text, cargo text, parecido real)` | Figuras con nombre parecido (trigramas), para avisar de duplicados antes de crear una |
| `social.hilo` | `p_publicacion_id uuid` | `TABLE(id uuid, responde_a_id uuid, autor_id uuid, profundidad integer, ruta uuid[], estado text, creado_en timestamp with time zone)` | Árbol completo de respuestas de una publicación (WITH RECURSIVE), en orden de lectura |
| `social.mi_papel` | `p_comunidad_id uuid, p_usuario_id uuid` | `text` | Papel de una persona en una comunidad (o nada si no es integrante) |
| `social.nombre_usuario_disponible` | `p_nombre text` | `text` | Disponibilidad de un nombre de usuario, para validar mientras se escribe |
| `social.publicacion_existe` | `p_id uuid` | `boolean` | Si existe la publicación. La usa verificación sin tener permiso sobre social (SECURITY DEFINER) *(SECURITY DEFINER)* |
| `social.puede` | `p_comunidad_id uuid, p_usuario_id uuid, p_accion text` | `boolean` | Permisos dentro de una comunidad según el papel |
| `social.puede_gestionar_figuras` | `p_usuario uuid` | `boolean` | Si la cuenta puede crear o editar figuras públicas (verificador o admin) |
| `social.puede_ver_publicacion` | `p_publicacion_id uuid, p_usuario_id uuid` | `boolean` | Visibilidad de una publicación (las de comunidades privadas, solo para integrantes) *(SECURITY DEFINER)* |
| `social.resolver_nombre` | `p_nombre text` | `uuid` | Id de la cuenta de un nombre de usuario actual o anterior |
| `social.rol_usuario` | `p_id uuid` | `text` | Rol de una cuenta (usuario, verificador o admin); la usan verificación y temas para validar permisos *(SECURITY DEFINER)* |
| `social.sesion_activa` | `p_jti uuid` | `TABLE(usuario_id uuid, nombre_usuario text, rol text)` | Usuario y rol de una sesión vigente; nada si venció, se revocó o la cuenta no está activa *(SECURITY DEFINER)* |
| `social.tendencias_basicas` | `p_desde timestamp with time zone, p_hasta timestamp with time zone` | `TABLE(etiqueta text, total_publicaciones bigint, total_autores bigint)` | Tendencias sin diversidad, para cuando el grafo no está disponible |
| `social.texto_para_verificar` | `p_tipo text, p_id uuid` | `text` | Texto plano que lee la verificación: vacío si la publicación visible no tiene texto (compartida sin comentario), NULL si fue retirada *(SECURITY DEFINER)* |
| `temas.actividad_tema` | `p_tema_id uuid, p_tramos integer` | `TABLE(tramo integer, desde timestamp with time zone, articulos integer)` | Artículos de un tema por tramo de su ventana; la suma es el total del tema |
| `temas.articulos_ventana` | `p_desde timestamp with time zone, p_hasta timestamp with time zone` | `TABLE(articulo_id uuid, medio text, titulo text, resumen text, publicado_en timestamp with time zone)` | Artículos de una ventana: la entrada de la agrupación en temas |
| `temas.buscar_figura` | `p_actor text` | `uuid` | Liga un actor a una figura registrada solo si el nombre coincide exactamente *(SECURITY DEFINER)* |
| `temas.cobertura_tema` | `p_tema_id uuid` | `TABLE(medio text, articulos integer, primero timestamp with time zone)` | Medios que cubren un tema: artículos de cada uno y hora del primero |
| `temas.declaracion_existe` | `p_id uuid` | `boolean` | Si existe la declaración reportada (SECURITY DEFINER, para verificación) *(SECURITY DEFINER)* |
| `temas.eventos_pendientes` | `p_consumidor text, p_tipos text[], p_limite integer` | `SETOF temas.evento_salida` | Eventos del outbox de temas que un consumidor todavía no procesó, en orden |
| `temas.imagen_vigente` | `p_tema_id uuid` | `TABLE(url text, autor text, url_autor text, url_foto text, color text)` | La imagen más reciente de un tema del día |
| `temas.pagina_tema` | `p_tema_id uuid` | `TABLE(tipo text, id uuid, medio text, titulo text, url text, publicado_en timestamp with time zone, actor text, figura_id uuid, texto_citado text)` | Artículos y declaraciones reportadas de un tema |
| `temas.temas_actuales` | — | `TABLE(tema_id uuid, posicion smallint, titulo text, etiqueta text, total_medios integer, total_articulos integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone)` | Los temas del día de la última ventana calculada |
| `temas.temas_sin_imagen` | `p_version text` | `TABLE(tema_id uuid, titulo text, etiqueta text, reutilizable jsonb)` | Temas del día que todavía no tienen imagen buscada |
| `temas.texto_para_verificar` | `p_declaracion_id uuid` | `text` | Texto de una declaración reportada con su fecha, para el servicio de verificación *(SECURITY DEFINER)* |
| `util.cifras_en_texto` | `p_texto text` | `numeric[]` | Cifras de un texto en formato colombiano (1.234,5), en orden de aparición y sin repetir |
| `util.nombre_comparable` | `p_nombre text` | `text` | Nombre en minúsculas y sin tildes, para comparar nombres de figuras |
| `util.texto_plano` | `p_texto text` | `text` | Texto sin las marcas de formato: lo que se cuenta, se busca y se verifica |
| `verificacion.afirmaciones_sin_guia` | `p_version text, p_limite integer` | `SETOF uuid` | Afirmaciones verificadas que todavía no tienen guía redactada *(SECURITY DEFINER)* |
| `verificacion.cifras_permitidas` | `p_verificacion_id uuid` | `numeric[]` | Cifras que puede usar la explicación de una verificación *(SECURITY DEFINER)* |
| `verificacion.clave_afirmacion` | `f jsonb` | `jsonb` | Lo que deben compartir dos lecturas de una afirmación para que haya consenso (decisión 33) |
| `verificacion.estado_enlace` | `p_enlace_id uuid` | `text` | pendiente, requiere_revision, sin_cifras o lista, a partir de sus fragmentos |
| `verificacion.estado_publicacion` | `p_publicacion_id uuid` | `text` | sin_cifras (es opinión), pendiente, lista o requiere_revision *(SECURITY DEFINER)* |
| `verificacion.eventos_pendientes` | `p_consumidor text, p_tipos text[], p_limite integer` | `SETOF verificacion.evento_salida` | Eventos del outbox de verificación que un consumidor todavía no procesó, en orden |
| `verificacion.fragmento_verificable` | `p_texto text` | `boolean` | Filtro previo de enlaces: cifra + palabra de los 8 indicadores, y al menos una cifra que no sea un año |
| `verificacion.guia_de` | `p_afirmacion_id uuid` | `jsonb` | Decisión 34: por qué (motivo y consejos), cómo comprobarlo (pasos y fuentes oficiales), la redacción neutral y verificaciones de otros medios *(SECURITY DEFINER)* |
| `verificacion.lecturas_coinciden` | `p_a jsonb, p_b jsonb` | `boolean` | Verdadero si dos lecturas dicen lo mismo: indicador, variante, periodo, territorio y valor |
| `verificacion.normalizar_lectura` | `p_lectura jsonb` | `jsonb` | Lectura de la IA en forma comparable (orden fijo, cifras sin ceros sobrantes) |
| `verificacion.requiere_extraccion` | `p_texto text` | `boolean` | Filtro previo sin IA: verdadero si el texto tiene una cifra y una palabra de los 8 indicadores |
| `verificacion.resumen_conclusiones` | `p_publicaciones uuid[], p_declaraciones uuid[], p_reportadas uuid[]` | `TABLE(conclusion text, total bigint, series text[])` | Conteo de conclusiones vigentes y series citadas de un conjunto de textos *(SECURITY DEFINER)* |
| `verificacion.texto_fragmento` | `p_id uuid` | `text` | Texto de un fragmento de enlace con su fecha de referencia, para verificarlo |
| `verificacion.verificacion_vigente` | `p_afirmacion_id uuid` | `SETOF verificacion.verificacion` | La versión vigente (la mayor) de la verificación de una afirmación |

## Triggers

| Tabla | Trigger | Momento | Eventos | Función | Propósito |
|---|---|---|---|---|---|
| `ia.credencial` | `credencial_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de ia.credencial |
| `ia.intento` | `intento_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en ia.intento, para que el historial no se pueda reescribir |
| `ia.trabajo` | `trabajo_aviso` | AFTER | INSERT · sentencia | `ia.avisar_trabajo` | Avisa con pg_notify al trabajador de IA que hay trabajos nuevos |
| `ia.trabajo` | `trabajo_cambios_permitidos` | BEFORE | UPDATE · fila | `ia.trabajo_cambios_permitidos` | La entrada de un trabajo de IA no cambia; solo su estado y su salida |
| `ia.trabajo` | `trabajo_huella` | BEFORE | INSERT · fila | `ia.calcular_huella` | Calcula la huella de la entrada para no pagar dos veces el mismo trabajo |
| `ia.trabajo` | `trabajo_sin_borrado` | BEFORE | DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide borrar filas en ia.trabajo, para que el historial no se pueda reescribir |
| `ia.trabajo` | `trabajo_transicion` | BEFORE | UPDATE · fila | `util.validar_transicion` | Máquina de estados: solo deja pasar los cambios de estado válidos en ia.trabajo |
| `oficial.alerta` | `alerta_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.alerta |
| `oficial.alerta` | `alerta_cambio_con_evento` | AFTER (diferido) | UPDATE · fila | `oficial.alerta_cambio_con_evento` | Diferido: cada cambio de estado de una alerta debe quedar en evento_alerta (auditoría) |
| `oficial.alerta` | `alerta_sin_borrado` | BEFORE | DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide borrar filas en oficial.alerta, para que el historial no se pueda reescribir |
| `oficial.alerta` | `alerta_solo_cambia_estado` | BEFORE | UPDATE · fila | `oficial.alerta_solo_cambia_estado` | En una alerta solo puede cambiar el estado |
| `oficial.alerta` | `alerta_transicion` | BEFORE | UPDATE · fila | `util.validar_transicion` | Máquina de estados: solo deja pasar los cambios de estado válidos en oficial.alerta |
| `oficial.aprobacion_serie` | `aprobacion_serie_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.aprobacion_serie, para que el historial no se pueda reescribir |
| `oficial.archivo_evidencia` | `archivo_evidencia_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.archivo_evidencia, para que el historial no se pueda reescribir |
| `oficial.archivo_original` | `archivo_original_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.archivo_original, para que el historial no se pueda reescribir |
| `oficial.brecha_contexto` | `brecha_contexto_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.brecha_contexto |
| `oficial.comparacion_contraste` | `comparacion_contraste_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.comparacion_contraste, para que el historial no se pueda reescribir |
| `oficial.descarga` | `descarga_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.descarga, para que el historial no se pueda reescribir |
| `oficial.diferencia_version` | `diferencia_version_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.diferencia_version |
| `oficial.evento_alerta` | `evento_alerta_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.evento_alerta, para que el historial no se pueda reescribir |
| `oficial.fuente` | `fuente_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.fuente |
| `oficial.indicador` | `indicador_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.indicador |
| `oficial.nota_serie` | `nota_serie_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.nota_serie |
| `oficial.observacion` | `observacion_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en oficial.observacion, para que el historial no se pueda reescribir |
| `oficial.serie` | `serie_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de oficial.serie |
| `social.bitacora_comunidad` | `bitacora_comunidad_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.bitacora_comunidad, para que el historial no se pueda reescribir |
| `social.bitacora_figura` | `bitacora_figura_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.bitacora_figura, para que el historial no se pueda reescribir |
| `social.cambio_rol` | `cambio_rol_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.cambio_rol, para que el historial no se pueda reescribir |
| `social.comunidad` | `comunidad_salida` | AFTER | INSERT, UPDATE · fila | `social.emitir_evento_comunidad` | Outbox: anota la comunidad creada o cambiada, para Neo4j |
| `social.declaracion` | `declaracion_cambios_permitidos` | BEFORE | UPDATE · fila | `social.declaracion_cambios_permitidos` | De una declaración solo cambia el estado de la promesa |
| `social.declaracion` | `declaracion_salida` | AFTER | INSERT · fila | `social.emitir_evento` | Outbox: anota el cambio de social.declaracion como evento en la misma transacción, para Neo4j |
| `social.declaracion` | `declaracion_sin_borrado` | BEFORE | DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide borrar filas en social.declaracion, para que el historial no se pueda reescribir |
| `social.entrega_evento` | `entrega_evento_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.entrega_evento, para que el historial no se pueda reescribir |
| `social.evento_salida` | `evento_salida_aviso` | AFTER | INSERT · sentencia | `social.avisar_evento` | Avisa con pg_notify al servicio de grafo que hay eventos nuevos |
| `social.evento_salida` | `evento_salida_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.evento_salida, para que el historial no se pueda reescribir |
| `social.figura_publica` | `figura_publica_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de social.figura_publica |
| `social.figura_publica` | `figura_publica_salida` | AFTER | INSERT · fila | `social.emitir_evento` | Outbox: anota el cambio de social.figura_publica como evento en la misma transacción, para Neo4j |
| `social.integrante` | `integrante_conservar_administrador` | BEFORE | UPDATE, DELETE · fila | `social.conservar_administrador` | Una comunidad nunca se queda sin administrador |
| `social.integrante` | `integrante_contar` | AFTER | INSERT, DELETE · fila | `social.contar_integrantes` | Actualiza total_integrantes de la comunidad |
| `social.integrante` | `integrante_salida` | AFTER | INSERT, DELETE · fila | `social.emitir_evento_comunidad` | Outbox: anota quién entra o sale de una comunidad, para Neo4j |
| `social.intento_acceso` | `intento_acceso_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.intento_acceso, para que el historial no se pueda reescribir |
| `social.mencion_figura` | `mencion_figura_salida` | AFTER | INSERT · fila | `social.emitir_evento` | Outbox: anota el cambio de social.mencion_figura como evento en la misma transacción, para Neo4j |
| `social.mencion_usuario` | `mencion_usuario_salida` | AFTER | INSERT · fila | `social.emitir_evento` | Outbox: anota el cambio de social.mencion_usuario como evento en la misma transacción, para Neo4j |
| `social.propuesta_figura` | `propuesta_figura_transicion` | BEFORE | UPDATE · fila | `util.validar_transicion` | Máquina de estados: solo deja pasar los cambios de estado válidos en social.propuesta_figura |
| `social.publicacion` | `publicacion_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de social.publicacion |
| `social.publicacion` | `publicacion_cambios_permitidos` | BEFORE | UPDATE · fila | `social.publicacion_cambios_permitidos` | El texto de una publicación no se edita: solo se retira |
| `social.publicacion` | `publicacion_comunidad_fija` | BEFORE | UPDATE · fila | `social.comunidad_de_publicacion_fija` | Una publicación no cambia de comunidad |
| `social.publicacion` | `publicacion_comunidad_salida` | AFTER | INSERT · fila | `social.emitir_evento_comunidad` | Outbox: anota que la publicación pertenece a una comunidad, para Neo4j |
| `social.publicacion` | `publicacion_contadores` | AFTER | INSERT, UPDATE · fila | `social.publicacion_contadores` | Actualiza total_respuestas y total_compartidas de la publicación original |
| `social.publicacion` | `publicacion_en_comunidad` | BEFORE | INSERT · fila | `social.publicacion_en_comunidad` | Solo los integrantes publican o responden dentro de una comunidad |
| `social.publicacion` | `publicacion_salida` | AFTER | INSERT, UPDATE · fila | `social.emitir_evento` | Outbox: anota el cambio de social.publicacion como evento en la misma transacción, para Neo4j |
| `social.publicacion` | `publicacion_sin_borrado` | BEFORE | DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide borrar filas en social.publicacion, para que el historial no se pueda reescribir |
| `social.publicacion` | `publicacion_transicion` | BEFORE | UPDATE · fila | `util.validar_transicion` | Máquina de estados: solo deja pasar los cambios de estado válidos en social.publicacion |
| `social.publicacion_etiqueta` | `publicacion_etiqueta_salida` | AFTER | INSERT · fila | `social.emitir_evento` | Outbox: anota el cambio de social.publicacion_etiqueta como evento en la misma transacción, para Neo4j |
| `social.reaccion` | `reaccion_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de social.reaccion |
| `social.reaccion` | `reaccion_contadores` | AFTER | INSERT, DELETE · fila | `social.reaccion_contadores` | Actualiza total_reacciones de la publicación |
| `social.reaccion` | `reaccion_salida` | AFTER | INSERT, UPDATE, DELETE · fila | `social.emitir_evento` | Outbox: anota el cambio de social.reaccion como evento en la misma transacción, para Neo4j |
| `social.seguimiento` | `seguimiento_salida` | AFTER | INSERT, DELETE · fila | `social.emitir_evento` | Outbox: anota el cambio de social.seguimiento como evento en la misma transacción, para Neo4j |
| `social.sesion` | `sesion_sin_borrado` | BEFORE | DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide borrar filas en social.sesion, para que el historial no se pueda reescribir |
| `social.sesion` | `sesion_solo_se_revoca` | BEFORE | UPDATE · fila | `social.sesion_solo_se_revoca` | De una sesión solo se puede llenar revocada_en, una vez |
| `social.solicitud_ingreso` | `solicitud_ingreso_transicion` | BEFORE | UPDATE · fila | `util.validar_transicion` | Máquina de estados: solo deja pasar los cambios de estado válidos en social.solicitud_ingreso |
| `social.tendencia` | `tendencia_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en social.tendencia, para que el historial no se pueda reescribir |
| `social.usuario` | `usuario_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de social.usuario |
| `social.usuario` | `usuario_conserva_un_admin` | AFTER | UPDATE · sentencia | `social.conservar_un_admin` | Siempre queda al menos un administrador activo |
| `social.usuario` | `usuario_desactivada_es_final` | BEFORE | UPDATE · fila | `social.desactivada_es_final` | Una cuenta desactivada no vuelve a activarse |
| `social.usuario` | `usuario_normalizar` | BEFORE | INSERT, UPDATE · fila | `social.usuario_normalizar` | Guarda correo y nombre de usuario en minúsculas |
| `social.usuario` | `usuario_perfil_salida` | AFTER | UPDATE · fila | `social.emitir_perfil_actualizado` | Outbox: avisa al grafo cuando cambia el nombre de usuario |
| `social.usuario` | `usuario_rol_por_procedimiento` | BEFORE | UPDATE · fila | `social.rol_solo_por_procedimiento` | El rol solo cambia con asignar_rol, que deja bitácora (auditoría) |
| `social.usuario` | `usuario_salida` | AFTER | INSERT, UPDATE · fila | `social.emitir_evento` | Outbox: anota el cambio de social.usuario como evento en la misma transacción, para Neo4j |
| `temas.articulo` | `articulo_huella` | BEFORE | INSERT · fila | `temas.calcular_huella` | Calcula la huella del artículo para no guardarlo dos veces |
| `temas.articulo` | `articulo_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.articulo, para que el historial no se pueda reescribir |
| `temas.declaracion_reportada` | `declaracion_reportada_salida` | AFTER | INSERT · fila | `temas.emitir_declaracion` | Outbox: manda la declaración reportada a verificar |
| `temas.declaracion_reportada` | `declaracion_reportada_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.declaracion_reportada, para que el historial no se pueda reescribir |
| `temas.declaracion_reportada` | `declaracion_reportada_validar` | BEFORE | INSERT · fila | `temas.validar_declaracion` | La cita debe aparecer textual en el artículo |
| `temas.entrega_evento` | `entrega_evento_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.entrega_evento, para que el historial no se pueda reescribir |
| `temas.evento_salida` | `evento_salida_aviso` | AFTER | INSERT · sentencia | `temas.avisar_evento` | Avisa con pg_notify que hay eventos nuevos de temas |
| `temas.evento_salida` | `evento_salida_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.evento_salida, para que el historial no se pueda reescribir |
| `temas.imagen_tema` | `imagen_tema_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.imagen_tema, para que el historial no se pueda reescribir |
| `temas.medio` | `medio_actualizado` | BEFORE | UPDATE · fila | `util.marcar_actualizado` | Pone actualizado_en = now() cada vez que cambia una fila de temas.medio |
| `temas.tema` | `tema_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.tema, para que el historial no se pueda reescribir |
| `temas.tema_articulo` | `tema_articulo_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en temas.tema_articulo, para que el historial no se pueda reescribir |
| `verificacion.afirmacion` | `afirmacion_cambios_permitidos` | BEFORE | UPDATE · fila | `verificacion.afirmacion_cambios_permitidos` | De una afirmación solo cambia su estado |
| `verificacion.afirmacion` | `afirmacion_destino_existe` | BEFORE | INSERT · fila | `verificacion.afirmacion_destino_existe` | El texto de donde sale la afirmación debe existir (integridad entre esquemas) |
| `verificacion.afirmacion` | `afirmacion_sin_borrado` | BEFORE | DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide borrar filas en verificacion.afirmacion, para que el historial no se pueda reescribir |
| `verificacion.afirmacion` | `afirmacion_transicion` | BEFORE | UPDATE · fila | `util.validar_transicion` | Máquina de estados: solo deja pasar los cambios de estado válidos en verificacion.afirmacion |
| `verificacion.consulta_externa` | `consulta_externa_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.consulta_externa, para que el historial no se pueda reescribir |
| `verificacion.enlace` | `enlace_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.enlace, para que el historial no se pueda reescribir |
| `verificacion.entrega_evento` | `entrega_evento_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.entrega_evento, para que el historial no se pueda reescribir |
| `verificacion.evento_salida` | `evento_salida_aviso` | AFTER | INSERT · sentencia | `verificacion.avisar_evento` | Avisa con pg_notify que hay eventos nuevos de verificación |
| `verificacion.evento_salida` | `evento_salida_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.evento_salida, para que el historial no se pueda reescribir |
| `verificacion.evidencia` | `evidencia_observacion_aceptada` | BEFORE | INSERT · fila | `verificacion.evidencia_observacion_aceptada` | Solo un dato oficial aceptado puede ser evidencia |
| `verificacion.evidencia` | `evidencia_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.evidencia, para que el historial no se pueda reescribir |
| `verificacion.fragmento_enlace` | `fragmento_enlace_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.fragmento_enlace, para que el historial no se pueda reescribir |
| `verificacion.guia_redactada` | `guia_redactada_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.guia_redactada, para que el historial no se pueda reescribir |
| `verificacion.resultado_prueba` | `resultado_prueba_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.resultado_prueba, para que el historial no se pueda reescribir |
| `verificacion.revision_humana` | `revision_humana_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.revision_humana, para que el historial no se pueda reescribir |
| `verificacion.revision_humana` | `revision_por_verificador` | BEFORE | INSERT · fila | `verificacion.revision_por_verificador` | Solo un verificador o administrador puede revisar |
| `verificacion.verificacion` | `explicacion_cifras_respaldadas` | AFTER (diferido) | INSERT · fila | `verificacion.explicacion_cifras_respaldadas` | Diferido: la explicación no puede citar números que no estén en la evidencia |
| `verificacion.verificacion` | `verificacion_refresca_conclusiones` | AFTER | INSERT · sentencia | `verificacion.refrescar_conclusiones` | Refresca la vista materializada conclusiones_por_indicador |
| `verificacion.verificacion` | `verificacion_salida` | AFTER | INSERT · fila | `verificacion.emitir_verificacion` | Outbox: publica la verificación para el grafo y la página |
| `verificacion.verificacion` | `verificacion_serie_existe` | BEFORE | INSERT · fila | `verificacion.verificacion_serie_existe` | La serie citada debe existir y estar aprobada |
| `verificacion.verificacion` | `verificacion_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.verificacion, para que el historial no se pueda reescribir |
| `verificacion.verificacion` | `verificacion_tiene_evidencia` | AFTER (diferido) | INSERT · fila | `verificacion.verificacion_tiene_evidencia` | Diferido: una conclusión con dato debe tener evidencia |
| `verificacion.verificacion_externa` | `verificacion_externa_solo_insercion` | BEFORE | UPDATE, DELETE · fila | `util.prohibir_cambios` | Solo inserción: impide modificar o borrar filas en verificacion.verificacion_externa, para que el historial no se pueda reescribir |

## Funciones de trigger

| Nombre | Parámetros | Propósito |
|---|---|---|
| `ia.avisar_trabajo` | — | Trigger: avisa con pg_notify que hay trabajos nuevos en la cola |
| `ia.calcular_huella` | — | Trigger: calcula la huella SHA-256 de la entrada de un trabajo de IA, para no repetir trabajos iguales |
| `ia.trabajo_cambios_permitidos` | — | Trigger: de un trabajo de IA solo cambian estado, salida, proveedor y fechas; la entrada queda fija |
| `oficial.alerta_cambio_con_evento` | — | Trigger diferido: cada cambio de estado de una alerta debe dejar su evento en evento_alerta en la misma transacción |
| `oficial.alerta_solo_cambia_estado` | — | Trigger: en una alerta solo puede cambiar el estado; el resto queda fijo |
| `social.avisar_evento` | — | Trigger: avisa con pg_notify que hay eventos nuevos en el outbox, para que el grafo no tenga que preguntar |
| `social.comunidad_de_publicacion_fija` | — | Trigger: una publicación no cambia de comunidad |
| `social.conservar_administrador` | — | Trigger: una comunidad nunca se queda sin administrador |
| `social.conservar_un_admin` | — | Impide quitar o desactivar al último administrador activo |
| `social.contar_integrantes` | — | Trigger: mantiene total_integrantes de la comunidad |
| `social.declaracion_cambios_permitidos` | — | Trigger: de una declaración solo cambia el estado de la promesa |
| `social.desactivada_es_final` | — | Trigger: una cuenta desactivada no vuelve a activarse |
| `social.emitir_evento` | — | Escribe en el outbox el evento de cada cambio de la red, en la misma transacción |
| `social.emitir_evento_comunidad` | — | Trigger: deja en el outbox los cambios de comunidades e integrantes, para el grafo |
| `social.emitir_perfil_actualizado` | — | Evento usuario_actualizado cuando cambia el nombre de usuario |
| `social.publicacion_cambios_permitidos` | — | Trigger: de una publicación solo cambian su estado (retirar), sus contadores y si está fijada; el texto no se edita |
| `social.publicacion_contadores` | — | Trigger: mantiene total_respuestas y total_compartidas de la publicación original |
| `social.publicacion_en_comunidad` | — | Trigger: solo los integrantes publican o responden dentro de una comunidad |
| `social.reaccion_contadores` | — | Trigger: mantiene total_reacciones de la publicación |
| `social.rol_solo_por_procedimiento` | — | Trigger: el rol de una cuenta solo cambia con asignar_rol, que deja bitácora |
| `social.sesion_solo_se_revoca` | — | Trigger: de una sesión solo se puede llenar revocada_en, una vez |
| `social.usuario_normalizar` | — | Trigger: guarda correo y nombre de usuario en minúsculas y sin espacios, para que sean únicos de verdad |
| `temas.avisar_evento` | — | Trigger: avisa con pg_notify que hay eventos nuevos en el outbox de temas |
| `temas.calcular_huella` | — | Trigger: calcula la huella de un artículo para no guardarlo dos veces |
| `temas.emitir_declaracion` | — | Trigger: deja en el outbox de temas cada declaración reportada nueva, para que la verifique el motor |
| `temas.validar_declaracion` | — | Trigger: la cita de una declaración reportada debe aparecer textual en el artículo |
| `util.marcar_actualizado` | — | Trigger que pone actualizado_en = now() en cada UPDATE |
| `util.prohibir_cambios` | — | Trigger de las tablas de solo inserción (historial y evidencia) |
| `util.validar_transicion` | — | Trigger genérico de máquina de estados: solo permite las transiciones que recibe como argumento |
| `verificacion.afirmacion_cambios_permitidos` | — | Trigger: de una afirmación solo cambia su estado; lo que dijo el texto queda fijo |
| `verificacion.afirmacion_destino_existe` | — | Trigger: la publicación, declaración o fragmento de donde sale la afirmación debe existir (integridad entre esquemas sin FK) |
| `verificacion.avisar_evento` | — | Trigger: avisa con pg_notify que hay eventos nuevos en el outbox de verificación |
| `verificacion.emitir_verificacion` | — | Trigger: deja en el outbox cada verificación publicada, para el grafo y la página |
| `verificacion.evidencia_observacion_aceptada` | — | Trigger: solo una observación oficial aceptada (no en cuarentena) puede ser evidencia |
| `verificacion.explicacion_cifras_respaldadas` | — | Trigger diferido: rechaza la explicación si cita un número que no está en la evidencia ni en lo que dijo el texto |
| `verificacion.refrescar_conclusiones` | — | Refresca verificacion.conclusiones_por_indicador (la llama el trigger tras cada verificación nueva) *(SECURITY DEFINER)* |
| `verificacion.revision_por_verificador` | — | Trigger: solo una cuenta con rol verificador o admin puede registrar una revisión humana |
| `verificacion.verificacion_serie_existe` | — | Trigger: la serie citada debe existir en el catálogo oficial y estar aprobada |
| `verificacion.verificacion_tiene_evidencia` | — | Trigger diferido: al confirmar, toda conclusión con dato debe tener evidencia |
