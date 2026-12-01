-- 01_schema.sql · Esquemas, extensiones, tablas, secuencias, restricciones, índices y comentarios de tablas y columnas
-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py (2026-11-30).
-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'
-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.

--
-- Name: ia; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA ia;

--
-- Name: SCHEMA ia; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA ia IS 'Cola de trabajos de IA, intentos y cuentas (sin secretos)';

--
-- Name: oficial; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA oficial;

--
-- Name: SCHEMA oficial; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA oficial IS 'Datos oficiales: fuentes, series, descargas, observaciones, contrastes y alertas';

--
-- Name: social; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA social;

--
-- Name: SCHEMA social; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA social IS 'Red social: usuarios, publicaciones, seguimientos, reacciones, etiquetas, figuras públicas y tendencias';

--
-- Name: temas; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA temas;

--
-- Name: SCHEMA temas; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA temas IS 'Temas del día: medios, artículos, temas y declaraciones reportadas por los medios';

--
-- Name: util; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA util;

--
-- Name: SCHEMA util; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA util IS 'Funciones genéricas de trigger que usan todos los esquemas; no tiene tablas';

--
-- Name: verificacion; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA verificacion;

--
-- Name: SCHEMA verificacion; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA verificacion IS 'Afirmaciones con cifras, verificaciones contra el dato oficial, evidencia y revisiones';

--
-- Name: trabajo; Type: TABLE; Schema: ia; Owner: -
--

CREATE TABLE ia.trabajo (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tipo text NOT NULL,
    version_prompt text NOT NULL,
    entrada jsonb NOT NULL,
    huella_entrada text NOT NULL,
    estado text DEFAULT 'en_cola'::text NOT NULL,
    salida jsonb,
    proximo_intento_en timestamp with time zone DEFAULT now() NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    terminado_en timestamp with time zone,
    proveedor text,
    CONSTRAINT trabajo_estado_valido CHECK ((estado = ANY (ARRAY['en_cola'::text, 'en_curso'::text, 'terminado'::text, 'fallido'::text]))),
    CONSTRAINT trabajo_fin_solo_si_cerrado CHECK (((estado = ANY (ARRAY['terminado'::text, 'fallido'::text])) = (terminado_en IS NOT NULL))),
    CONSTRAINT trabajo_proveedor_valido CHECK ((proveedor ~ '^[a-z0-9_]{2,30}$'::text)),
    CONSTRAINT trabajo_salida_solo_si_terminado CHECK (((estado = 'terminado'::text) = (salida IS NOT NULL))),
    CONSTRAINT trabajo_tipo_valido CHECK ((tipo = ANY (ARRAY['extraer_afirmaciones'::text, 'redactar_explicacion'::text, 'agrupar_temas'::text, 'extraer_declaraciones'::text, 'redactar_guia'::text, 'juzgar_neutralidad'::text])))
);

--
-- Name: TABLE trabajo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TABLE ia.trabajo IS 'Cola de trabajos de IA. La salida solo se guarda después de validar su formato';

--
-- Name: COLUMN trabajo.id; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN trabajo.tipo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.tipo IS 'Qué se le pide a la IA (extraer_afirmaciones, agrupar_temas, redactar_guia…)';

--
-- Name: COLUMN trabajo.version_prompt; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.version_prompt IS 'Versión del prompt usada';

--
-- Name: COLUMN trabajo.entrada; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.entrada IS 'Texto o datos de entrada en JSON';

--
-- Name: COLUMN trabajo.huella_entrada; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.huella_entrada IS 'Huella SHA-256 de la entrada: evita pagar dos veces el mismo trabajo';

--
-- Name: COLUMN trabajo.estado; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.estado IS 'en_cola, en_curso, terminado o fallido';

--
-- Name: COLUMN trabajo.salida; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.salida IS 'Respuesta del modelo ya validada, en JSON';

--
-- Name: COLUMN trabajo.proximo_intento_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.proximo_intento_en IS 'Cuándo se puede volver a intentar si falló';

--
-- Name: COLUMN trabajo.creado_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN trabajo.terminado_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.terminado_en IS 'Cuándo quedó terminado o fallido';

--
-- Name: COLUMN trabajo.proveedor; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.trabajo.proveedor IS 'Proveedor exigido (consenso); nulo si cualquiera sirve';

--
-- Name: evento_salida; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.evento_salida (
    id bigint NOT NULL,
    tipo_entidad text NOT NULL,
    entidad_id text NOT NULL,
    tipo_evento text NOT NULL,
    datos jsonb NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE evento_salida; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.evento_salida IS 'Outbox: cada cambio de la red queda como evento en la misma transacción. Solo inserción';

--
-- Name: COLUMN evento_salida.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.evento_salida.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN evento_salida.tipo_entidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.evento_salida.tipo_entidad IS 'Tipo de lo que cambió (publicación, seguimiento, verificación…)';

--
-- Name: COLUMN evento_salida.entidad_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.evento_salida.entidad_id IS 'Identificador de lo que cambió';

--
-- Name: COLUMN evento_salida.tipo_evento; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.evento_salida.tipo_evento IS 'Qué pasó (creada, retirada, borrada…)';

--
-- Name: COLUMN evento_salida.datos; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.evento_salida.datos IS 'Datos del evento en JSON, lo que necesita el consumidor para aplicarlo';

--
-- Name: COLUMN evento_salida.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.evento_salida.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: evento_salida; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.evento_salida (
    id bigint NOT NULL,
    tipo_entidad text NOT NULL,
    entidad_id text NOT NULL,
    tipo_evento text NOT NULL,
    datos jsonb NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE evento_salida; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.evento_salida IS 'Outbox de temas: eventos que leen otros servicios (declaraciones reportadas)';

--
-- Name: COLUMN evento_salida.id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.evento_salida.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN evento_salida.tipo_entidad; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.evento_salida.tipo_entidad IS 'Tipo de lo que cambió (publicación, seguimiento, verificación…)';

--
-- Name: COLUMN evento_salida.entidad_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.evento_salida.entidad_id IS 'Identificador de lo que cambió';

--
-- Name: COLUMN evento_salida.tipo_evento; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.evento_salida.tipo_evento IS 'Qué pasó (creada, retirada, borrada…)';

--
-- Name: COLUMN evento_salida.datos; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.evento_salida.datos IS 'Datos del evento en JSON, lo que necesita el consumidor para aplicarlo';

--
-- Name: COLUMN evento_salida.creado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.evento_salida.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: evento_salida; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.evento_salida (
    id bigint NOT NULL,
    tipo_entidad text NOT NULL,
    entidad_id text NOT NULL,
    tipo_evento text NOT NULL,
    datos jsonb NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE evento_salida; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.evento_salida IS 'Outbox de verificación: verificaciones publicadas y fragmentos de enlaces';

--
-- Name: COLUMN evento_salida.id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evento_salida.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN evento_salida.tipo_entidad; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evento_salida.tipo_entidad IS 'Tipo de lo que cambió (publicación, seguimiento, verificación…)';

--
-- Name: COLUMN evento_salida.entidad_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evento_salida.entidad_id IS 'Identificador de lo que cambió';

--
-- Name: COLUMN evento_salida.tipo_evento; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evento_salida.tipo_evento IS 'Qué pasó (creada, retirada, borrada…)';

--
-- Name: COLUMN evento_salida.datos; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evento_salida.datos IS 'Datos del evento en JSON, lo que necesita el consumidor para aplicarlo';

--
-- Name: COLUMN evento_salida.creado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evento_salida.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: verificacion; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.verificacion (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    afirmacion_id uuid NOT NULL,
    version smallint NOT NULL,
    codigo_serie text,
    conclusion text NOT NULL,
    explicacion text NOT NULL,
    explicacion_validada boolean NOT NULL,
    version_motor text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    motivo_sin_dato text,
    CONSTRAINT verificacion_conclusion_valida CHECK ((conclusion = ANY (ARRAY['se_sostiene'::text, 'se_debilita'::text, 'se_invierte'::text, 'sin_dato_comparable'::text]))),
    CONSTRAINT verificacion_explicacion_valida CHECK ((length(TRIM(BOTH FROM explicacion)) >= 1)),
    CONSTRAINT verificacion_motivo_solo_sin_dato CHECK (((motivo_sin_dato IS NULL) OR (conclusion = 'sin_dato_comparable'::text))),
    CONSTRAINT verificacion_serie_si_hay_dato CHECK (((codigo_serie IS NULL) = (conclusion = 'sin_dato_comparable'::text))),
    CONSTRAINT verificacion_version_positiva CHECK ((version >= 1))
);

--
-- Name: TABLE verificacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.verificacion IS 'Conclusión versionada; la vigente es la de mayor versión. Solo inserción';

--
-- Name: COLUMN verificacion.id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN verificacion.afirmacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.afirmacion_id IS 'Afirmación verificada (llave foránea)';

--
-- Name: COLUMN verificacion.version; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.version IS 'Versión de la conclusión: la vigente es la mayor';

--
-- Name: COLUMN verificacion.codigo_serie; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.codigo_serie IS 'Serie oficial usada (vacía si no hay dato comparable)';

--
-- Name: COLUMN verificacion.conclusion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.conclusion IS 'se_sostiene, se_debilita, se_invierte o sin_dato_comparable';

--
-- Name: COLUMN verificacion.explicacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.explicacion IS 'Explicación; un trigger rechaza cifras que no estén en la evidencia';

--
-- Name: COLUMN verificacion.explicacion_validada; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.explicacion_validada IS 'Si la explicación pasó el validador de cifras';

--
-- Name: COLUMN verificacion.version_motor; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.version_motor IS 'Versión del motor de reglas que la produjo';

--
-- Name: COLUMN verificacion.creado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN verificacion.motivo_sin_dato; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion.motivo_sin_dato IS 'Por qué no hubo dato comparable (llave foránea)';

--
-- Name: credencial; Type: TABLE; Schema: ia; Owner: -
--

CREATE TABLE ia.credencial (
    alias text NOT NULL,
    proveedor text NOT NULL,
    habilitada boolean DEFAULT true NOT NULL,
    pausada_hasta timestamp with time zone,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT credencial_alias_valido CHECK ((alias ~ '^[a-z0-9_]{3,40}$'::text)),
    CONSTRAINT credencial_proveedor_valido CHECK ((proveedor ~ '^[a-z0-9_]{2,30}$'::text))
);

--
-- Name: TABLE credencial; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TABLE ia.credencial IS 'Cuentas del proveedor de IA por alias. No hay columna para la llave secreta';

--
-- Name: COLUMN credencial.alias; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.credencial.alias IS 'Nombre de la cuenta del proveedor (llave primaria). La llave secreta vive en .env, nunca en la base';

--
-- Name: COLUMN credencial.proveedor; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.credencial.proveedor IS 'Proveedor de IA de la cuenta (groq, gemini, openrouter)';

--
-- Name: COLUMN credencial.habilitada; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.credencial.habilitada IS 'Si la cuenta se puede usar';

--
-- Name: COLUMN credencial.pausada_hasta; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.credencial.pausada_hasta IS 'Hasta cuándo no se usa por haber alcanzado el límite del proveedor';

--
-- Name: COLUMN credencial.creado_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.credencial.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN credencial.actualizado_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.credencial.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: intento; Type: TABLE; Schema: ia; Owner: -
--

CREATE TABLE ia.intento (
    trabajo_id uuid NOT NULL,
    numero smallint NOT NULL,
    credencial_alias text NOT NULL,
    modelo text NOT NULL,
    resultado text NOT NULL,
    tokens_entrada integer,
    tokens_salida integer,
    error text,
    iniciado_en timestamp with time zone NOT NULL,
    terminado_en timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    CONSTRAINT intento_error_si_falla CHECK (((resultado = 'ok'::text) = (error IS NULL))),
    CONSTRAINT intento_fechas_validas CHECK ((terminado_en >= iniciado_en)),
    CONSTRAINT intento_numero_positivo CHECK ((numero >= 1)),
    CONSTRAINT intento_resultado_valido CHECK ((resultado = ANY (ARRAY['ok'::text, 'limite_alcanzado'::text, 'error_proveedor'::text, 'salida_invalida'::text]))),
    CONSTRAINT intento_tokens_positivos CHECK (((COALESCE(tokens_entrada, 0) >= 0) AND (COALESCE(tokens_salida, 0) >= 0)))
);

--
-- Name: TABLE intento; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TABLE ia.intento IS 'Historial de llamadas al proveedor: cuenta, modelo, tokens y resultado. Solo inserción';

--
-- Name: COLUMN intento.trabajo_id; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.trabajo_id IS 'Trabajo de IA al que pertenece el intento (llave foránea)';

--
-- Name: COLUMN intento.numero; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.numero IS 'Número del intento dentro del trabajo (1, 2, 3…)';

--
-- Name: COLUMN intento.credencial_alias; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.credencial_alias IS 'Cuenta del proveedor que se usó (llave foránea)';

--
-- Name: COLUMN intento.modelo; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.modelo IS 'Modelo de IA que respondió';

--
-- Name: COLUMN intento.resultado; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.resultado IS 'ok, limite_alcanzado, error_proveedor o salida_invalida';

--
-- Name: COLUMN intento.tokens_entrada; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.tokens_entrada IS 'Tokens enviados al modelo';

--
-- Name: COLUMN intento.tokens_salida; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.tokens_salida IS 'Tokens que devolvió el modelo';

--
-- Name: COLUMN intento.error; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.error IS 'Mensaje de error, si lo hubo';

--
-- Name: COLUMN intento.iniciado_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.iniciado_en IS 'Cuándo empezó la llamada';

--
-- Name: COLUMN intento.terminado_en; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON COLUMN ia.intento.terminado_en IS 'Cuándo terminó la llamada';

--
-- Name: alerta; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.alerta (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    serie_id uuid NOT NULL,
    observacion_id uuid NOT NULL,
    periodo text NOT NULL,
    territorio text NOT NULL,
    tipo text NOT NULL,
    valor numeric,
    estado text DEFAULT 'abierta'::text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT alerta_estado_valido CHECK ((estado = ANY (ARRAY['abierta'::text, 'cerrada'::text]))),
    CONSTRAINT alerta_tipo_valido CHECK ((tipo = ANY (ARRAY['valor_faltante'::text, 'fuera_de_rango'::text, 'hueco_anterior'::text, 'duplicada'::text, 'salto'::text, 'no_creciente'::text, 'contraste_no_coincide'::text, 'valor_productor_usado'::text, 'historia_cambio'::text])))
);

--
-- Name: TABLE alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.alerta IS 'Marca que pide revisión humana. Solo cambia de estado, y siempre con su evento';

--
-- Name: COLUMN alerta.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN alerta.serie_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.serie_id IS 'Serie con el problema (llave foránea)';

--
-- Name: COLUMN alerta.observacion_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.observacion_id IS 'Observación que lo produjo (llave foránea)';

--
-- Name: COLUMN alerta.periodo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.periodo IS 'Periodo afectado (AAAA, AAAA-MM o AAAA-MM-DD)';

--
-- Name: COLUMN alerta.territorio; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.territorio IS 'Territorio afectado (national o código del departamento)';

--
-- Name: COLUMN alerta.tipo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.tipo IS 'Problema detectado (valor_faltante, fuera_de_rango, salto, contraste_no_coincide…)';

--
-- Name: COLUMN alerta.valor; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.valor IS 'Valor que causó la alerta';

--
-- Name: COLUMN alerta.estado; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.estado IS 'abierta o cerrada';

--
-- Name: COLUMN alerta.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN alerta.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.alerta.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: aprobacion_serie; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.aprobacion_serie (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    serie_id uuid NOT NULL,
    estado text NOT NULL,
    huella_contenido text,
    aprobada_por text,
    aprobada_el date,
    comentarios text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT aprobacion_serie_estado_valido CHECK ((estado = ANY (ARRAY['pendiente'::text, 'aprobada'::text, 'rechazada'::text])))
);

--
-- Name: TABLE aprobacion_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.aprobacion_serie IS 'Cada estado de aprobación visto en git, aunque la ficha cambie después. Solo inserción';

--
-- Name: COLUMN aprobacion_serie.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN aprobacion_serie.serie_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.serie_id IS 'Serie aprobada (llave foránea)';

--
-- Name: COLUMN aprobacion_serie.estado; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.estado IS 'pendiente, aprobada o rechazada';

--
-- Name: COLUMN aprobacion_serie.huella_contenido; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.huella_contenido IS 'Huella de la ficha que se aprobó: si la ficha cambia, la aprobación no vale';

--
-- Name: COLUMN aprobacion_serie.aprobada_por; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.aprobada_por IS 'Quién la aprobó';

--
-- Name: COLUMN aprobacion_serie.aprobada_el; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.aprobada_el IS 'Fecha de la aprobación';

--
-- Name: COLUMN aprobacion_serie.comentarios; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.comentarios IS 'Comentarios de quien revisó';

--
-- Name: COLUMN aprobacion_serie.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.aprobacion_serie.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: archivo_evidencia; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.archivo_evidencia (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    manifiesto text NOT NULL,
    fuente text NOT NULL,
    url text NOT NULL,
    descargado_en timestamp with time zone NOT NULL,
    sha256 text NOT NULL,
    tamano bigint NOT NULL,
    ubicacion text NOT NULL,
    cambio boolean NOT NULL,
    ultima_modificacion text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE archivo_evidencia; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.archivo_evidencia IS 'Líneas de los manifiestos de evidencia (publicaciones oficiales descargadas). Solo inserción';

--
-- Name: COLUMN archivo_evidencia.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN archivo_evidencia.manifiesto; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.manifiesto IS 'Manifiesto de evidencia del que sale la línea';

--
-- Name: COLUMN archivo_evidencia.fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.fuente IS 'Fuente oficial que publicó el archivo';

--
-- Name: COLUMN archivo_evidencia.url; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.url IS 'Dirección de donde se descargó';

--
-- Name: COLUMN archivo_evidencia.descargado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.descargado_en IS 'Cuándo se descargó';

--
-- Name: COLUMN archivo_evidencia.sha256; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.sha256 IS 'Huella SHA-256 del archivo';

--
-- Name: COLUMN archivo_evidencia.tamano; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.tamano IS 'Tamaño en bytes';

--
-- Name: COLUMN archivo_evidencia.ubicacion; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.ubicacion IS 'Ruta del archivo guardado';

--
-- Name: COLUMN archivo_evidencia.cambio; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.cambio IS 'Si cambió frente a la descarga anterior del mismo archivo';

--
-- Name: COLUMN archivo_evidencia.ultima_modificacion; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.ultima_modificacion IS 'Fecha de modificación que declara el servidor de la fuente';

--
-- Name: COLUMN archivo_evidencia.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_evidencia.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: archivo_original; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.archivo_original (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    descarga_id uuid NOT NULL,
    nombre text NOT NULL,
    url text NOT NULL,
    sha256 text NOT NULL,
    ubicacion text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE archivo_original; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.archivo_original IS 'Los archivos originales de una descarga, con su huella. Solo inserción';

--
-- Name: COLUMN archivo_original.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN archivo_original.descarga_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.descarga_id IS 'Descarga a la que pertenece (llave foránea)';

--
-- Name: COLUMN archivo_original.nombre; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.nombre IS 'Nombre del archivo';

--
-- Name: COLUMN archivo_original.url; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.url IS 'Dirección de donde se descargó';

--
-- Name: COLUMN archivo_original.sha256; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.sha256 IS 'Huella SHA-256 del archivo';

--
-- Name: COLUMN archivo_original.ubicacion; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.ubicacion IS 'Ruta del archivo guardado';

--
-- Name: COLUMN archivo_original.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.archivo_original.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: brecha_contexto; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.brecha_contexto (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo text NOT NULL,
    nombre text NOT NULL,
    explicacion text NOT NULL,
    prueba text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE brecha_contexto; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.brecha_contexto IS 'Catálogo de brechas de contexto que detectan las pruebas de robustez';

--
-- Name: COLUMN brecha_contexto.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN brecha_contexto.codigo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.codigo IS 'Código único de la brecha';

--
-- Name: COLUMN brecha_contexto.nombre; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.nombre IS 'Nombre corto para mostrar';

--
-- Name: COLUMN brecha_contexto.explicacion; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.explicacion IS 'Qué contexto le falta a la cifra cuando aparece la brecha';

--
-- Name: COLUMN brecha_contexto.prueba; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.prueba IS 'Prueba de robustez que la detecta';

--
-- Name: COLUMN brecha_contexto.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN brecha_contexto.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.brecha_contexto.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: comparacion_contraste; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.comparacion_contraste (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    observacion_id uuid NOT NULL,
    fuente text NOT NULL,
    nivel text NOT NULL,
    periodo_comparado text NOT NULL,
    valor_fuente numeric,
    valor_serie numeric,
    tolerancia numeric NOT NULL,
    resultado text NOT NULL,
    diferencia_conocida boolean DEFAULT false NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT comparacion_contraste_nivel_valido CHECK ((nivel = ANY (ARRAY['mensual'::text, 'anual'::text]))),
    CONSTRAINT comparacion_contraste_resultado_valido CHECK ((resultado = ANY (ARRAY['paso'::text, 'pendiente'::text, 'fallo'::text])))
);

--
-- Name: TABLE comparacion_contraste; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.comparacion_contraste IS 'Cada comparación contra una segunda fuente detrás del estado de contraste. Solo inserción';

--
-- Name: COLUMN comparacion_contraste.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN comparacion_contraste.observacion_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.observacion_id IS 'Observación comparada (llave foránea)';

--
-- Name: COLUMN comparacion_contraste.fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.fuente IS 'Segunda fuente usada para contrastar';

--
-- Name: COLUMN comparacion_contraste.nivel; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.nivel IS 'mensual o anual';

--
-- Name: COLUMN comparacion_contraste.periodo_comparado; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.periodo_comparado IS 'Periodo que se comparó';

--
-- Name: COLUMN comparacion_contraste.valor_fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.valor_fuente IS 'Valor que publica la segunda fuente';

--
-- Name: COLUMN comparacion_contraste.valor_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.valor_serie IS 'Valor de nuestra serie';

--
-- Name: COLUMN comparacion_contraste.tolerancia; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.tolerancia IS 'Diferencia máxima aceptada';

--
-- Name: COLUMN comparacion_contraste.resultado; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.resultado IS 'paso, pendiente o fallo';

--
-- Name: COLUMN comparacion_contraste.diferencia_conocida; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.diferencia_conocida IS 'Si es una diferencia ya documentada entre fuentes';

--
-- Name: COLUMN comparacion_contraste.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.comparacion_contraste.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: consulta_fuente; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.consulta_fuente (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo_indicador text NOT NULL,
    orden smallint DEFAULT 1 NOT NULL,
    nombre text NOT NULL,
    url text NOT NULL,
    como_leer text NOT NULL,
    CONSTRAINT consulta_fuente_como_leer CHECK (((length(como_leer) >= 20) AND (length(como_leer) <= 400))),
    CONSTRAINT consulta_fuente_indicador_valido CHECK ((codigo_indicador = ANY (ARRAY['inflation'::text, 'unemployment'::text, 'minimum_wage'::text, 'public_debt'::text, 'homicides'::text, 'theft'::text, 'extortion'::text, 'kidnapping'::text]))),
    CONSTRAINT consulta_fuente_url_oficial CHECK ((url ~ '^https://([a-z0-9-]+\.)*gov\.co(/|$)'::text))
);

--
-- Name: TABLE consulta_fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.consulta_fuente IS 'Páginas oficiales donde una persona puede comprobar cada indicador por su cuenta';

--
-- Name: COLUMN consulta_fuente.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.consulta_fuente.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN consulta_fuente.codigo_indicador; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.consulta_fuente.codigo_indicador IS 'Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping)';

--
-- Name: COLUMN consulta_fuente.orden; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.consulta_fuente.orden IS 'Orden en que se muestra';

--
-- Name: COLUMN consulta_fuente.nombre; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.consulta_fuente.nombre IS 'Nombre de la página oficial';

--
-- Name: COLUMN consulta_fuente.url; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.consulta_fuente.url IS 'Dirección de la página oficial';

--
-- Name: COLUMN consulta_fuente.como_leer; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.consulta_fuente.como_leer IS 'Cómo encontrar el dato en esa página';

--
-- Name: descarga; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.descarga (
    id uuid NOT NULL,
    serie_id uuid NOT NULL,
    canal text NOT NULL,
    descargado_en timestamp with time zone NOT NULL,
    actualizado_fuente text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE descarga; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.descarga IS 'Una descarga de una serie desde su canal. Solo inserción';

--
-- Name: COLUMN descarga.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.descarga.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN descarga.serie_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.descarga.serie_id IS 'Serie descargada (llave foránea)';

--
-- Name: COLUMN descarga.canal; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.descarga.canal IS 'Canal por el que se descargó (SUAMECA, datos.gov.co, web del DANE…)';

--
-- Name: COLUMN descarga.descargado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.descarga.descargado_en IS 'Cuándo se descargó';

--
-- Name: COLUMN descarga.actualizado_fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.descarga.actualizado_fuente IS 'Fecha de actualización que declara la fuente';

--
-- Name: COLUMN descarga.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.descarga.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: diferencia_version; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.diferencia_version (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    serie_id uuid NOT NULL,
    periodo text NOT NULL,
    nivel text NOT NULL,
    fuente text NOT NULL,
    valor_fuente numeric NOT NULL,
    valor_serie numeric NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT diferencia_version_nivel_valido CHECK ((nivel = ANY (ARRAY['mensual'::text, 'anual'::text])))
);

--
-- Name: TABLE diferencia_version; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.diferencia_version IS 'Diferencias conocidas entre fuentes, con el valor exacto de cada una. Copia de git';

--
-- Name: COLUMN diferencia_version.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN diferencia_version.serie_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.serie_id IS 'Serie (llave foránea)';

--
-- Name: COLUMN diferencia_version.periodo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.periodo IS 'Periodo con la diferencia';

--
-- Name: COLUMN diferencia_version.nivel; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.nivel IS 'mensual o anual';

--
-- Name: COLUMN diferencia_version.fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.fuente IS 'Fuente que publica el otro valor';

--
-- Name: COLUMN diferencia_version.valor_fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.valor_fuente IS 'Valor de esa fuente';

--
-- Name: COLUMN diferencia_version.valor_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.valor_serie IS 'Valor de nuestra serie';

--
-- Name: COLUMN diferencia_version.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN diferencia_version.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.diferencia_version.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: evento_alerta; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.evento_alerta (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    alerta_id uuid NOT NULL,
    evento text NOT NULL,
    actor text NOT NULL,
    motivo text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT evento_alerta_evento_valido CHECK ((evento = ANY (ARRAY['abierta'::text, 'comentada'::text, 'cerrada'::text, 'reabierta'::text])))
);

--
-- Name: TABLE evento_alerta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.evento_alerta IS 'Historial de cada alerta: quién, cuándo y por qué. Solo inserción';

--
-- Name: COLUMN evento_alerta.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.evento_alerta.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN evento_alerta.alerta_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.evento_alerta.alerta_id IS 'Alerta (llave foránea)';

--
-- Name: COLUMN evento_alerta.evento; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.evento_alerta.evento IS 'abierta, comentada, cerrada o reabierta';

--
-- Name: COLUMN evento_alerta.actor; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.evento_alerta.actor IS 'Quién hizo el cambio';

--
-- Name: COLUMN evento_alerta.motivo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.evento_alerta.motivo IS 'Por qué';

--
-- Name: COLUMN evento_alerta.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.evento_alerta.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: fuente; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.fuente (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo text NOT NULL,
    nombre text NOT NULL,
    rol text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT fuente_rol_valido CHECK ((rol = ANY (ARRAY['productor'::text, 'canal_acceso'::text])))
);

--
-- Name: TABLE fuente; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.fuente IS 'Productores (DANE, Policía…) y canales de acceso (SUAMECA, datos.gov.co). Copia de git';

--
-- Name: COLUMN fuente.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.fuente.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN fuente.codigo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.fuente.codigo IS 'Código único (dane, policia, banrep…)';

--
-- Name: COLUMN fuente.nombre; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.fuente.nombre IS 'Nombre oficial';

--
-- Name: COLUMN fuente.rol; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.fuente.rol IS 'productor (quien mide) o canal_acceso (por donde se descarga)';

--
-- Name: COLUMN fuente.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.fuente.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN fuente.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.fuente.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: indicador; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.indicador (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo text NOT NULL,
    categoria text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT indicador_categoria_valida CHECK ((categoria = ANY (ARRAY['economia'::text, 'seguridad'::text])))
);

--
-- Name: TABLE indicador; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.indicador IS 'Los 8 indicadores de la v1. Copia de git';

--
-- Name: COLUMN indicador.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.indicador.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN indicador.codigo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.indicador.codigo IS 'Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping)';

--
-- Name: COLUMN indicador.categoria; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.indicador.categoria IS 'economia o seguridad';

--
-- Name: COLUMN indicador.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.indicador.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN indicador.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.indicador.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: nota_serie; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.nota_serie (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    serie_id uuid NOT NULL,
    clave_nota text NOT NULL,
    tipo text NOT NULL,
    vigente_desde text,
    vigente_hasta text,
    estado text NOT NULL,
    contenido jsonb NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL
);

--
-- Name: TABLE nota_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.nota_serie IS 'Notas de una serie (cambios de metodología, conflictos entre fuentes). Copia de git';

--
-- Name: COLUMN nota_serie.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN nota_serie.serie_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.serie_id IS 'Serie (llave foránea)';

--
-- Name: COLUMN nota_serie.clave_nota; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.clave_nota IS 'Clave estable de la nota en el catálogo';

--
-- Name: COLUMN nota_serie.tipo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.tipo IS 'Clase de nota (cambio de metodología, conflicto entre fuentes…)';

--
-- Name: COLUMN nota_serie.vigente_desde; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.vigente_desde IS 'Desde qué periodo aplica';

--
-- Name: COLUMN nota_serie.vigente_hasta; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.vigente_hasta IS 'Hasta qué periodo aplica (vacío si sigue vigente)';

--
-- Name: COLUMN nota_serie.estado; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.estado IS 'Si la nota está vigente o fue reemplazada';

--
-- Name: COLUMN nota_serie.contenido; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.contenido IS 'Texto de la nota';

--
-- Name: COLUMN nota_serie.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN nota_serie.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.nota_serie.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: observacion; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.observacion (
    id uuid NOT NULL,
    secuencia bigint NOT NULL,
    serie_id uuid NOT NULL,
    descarga_id uuid NOT NULL,
    periodo text NOT NULL,
    territorio text NOT NULL,
    valor numeric,
    estado text NOT NULL,
    estado_contraste text NOT NULL,
    nivel_contraste text,
    marcas text[] DEFAULT '{}'::text[] NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT observacion_estado_contraste_valido CHECK ((estado_contraste = ANY (ARRAY['paso'::text, 'pendiente'::text, 'no_aplica'::text, 'no_disponible'::text, 'fallo'::text]))),
    CONSTRAINT observacion_estado_valido CHECK ((estado = ANY (ARRAY['en_cuarentena'::text, 'aceptada'::text]))),
    CONSTRAINT observacion_marcas_validas CHECK ((marcas <@ ARRAY['valor_faltante'::text, 'fuera_de_rango'::text, 'hueco_anterior'::text, 'duplicada'::text, 'salto'::text, 'no_creciente'::text, 'contraste_pendiente'::text, 'contraste_no_coincide'::text, 'sin_segunda_fuente'::text, 'contraste_no_disponible'::text, 'diferencia_version_conocida'::text, 'valor_productor_usado'::text, 'historia_cambio'::text])),
    CONSTRAINT observacion_nivel_contraste_valido CHECK ((nivel_contraste = ANY (ARRAY['mensual'::text, 'anual'::text]))),
    CONSTRAINT observacion_periodo_valido CHECK ((periodo ~ '^\d{4}(-\d{2}(-\d{2})?)?$'::text))
);

--
-- Name: TABLE observacion; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.observacion IS 'Un valor oficial de un periodo; una versión nueva es una fila nueva. Solo inserción';

--
-- Name: COLUMN observacion.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN observacion.secuencia; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.secuencia IS 'Orden de llegada: para un mismo periodo y territorio manda la secuencia mayor';

--
-- Name: COLUMN observacion.serie_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.serie_id IS 'Serie (llave foránea)';

--
-- Name: COLUMN observacion.descarga_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.descarga_id IS 'Descarga de donde salió el valor (llave foránea)';

--
-- Name: COLUMN observacion.periodo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.periodo IS 'Periodo (AAAA, AAAA-MM o AAAA-MM-DD)';

--
-- Name: COLUMN observacion.territorio; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.territorio IS 'national o código del departamento';

--
-- Name: COLUMN observacion.valor; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.valor IS 'Valor oficial, tal como lo publica la fuente';

--
-- Name: COLUMN observacion.estado; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.estado IS 'en_cuarentena o aceptada: solo lo aceptado se usa para verificar';

--
-- Name: COLUMN observacion.estado_contraste; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.estado_contraste IS 'Resultado del contraste con una segunda fuente (paso, pendiente, no_aplica, no_disponible, fallo)';

--
-- Name: COLUMN observacion.nivel_contraste; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.nivel_contraste IS 'mensual o anual';

--
-- Name: COLUMN observacion.marcas; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.marcas IS 'Problemas detectados por las pruebas de calidad (los siete filtros)';

--
-- Name: COLUMN observacion.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.observacion.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: observacion_secuencia_seq; Type: SEQUENCE; Schema: oficial; Owner: -
--

ALTER TABLE oficial.observacion ALTER COLUMN secuencia ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME oficial.observacion_secuencia_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: serie; Type: TABLE; Schema: oficial; Owner: -
--

CREATE TABLE oficial.serie (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo text NOT NULL,
    indicador_id uuid NOT NULL,
    fuente_productora_id uuid NOT NULL,
    fuente_canal_id uuid NOT NULL,
    variante text NOT NULL,
    nombre text NOT NULL,
    unidad text NOT NULL,
    etiqueta_unidad text NOT NULL,
    frecuencia text NOT NULL,
    geografia text NOT NULL,
    huella_contenido text NOT NULL,
    aprobada boolean NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT serie_frecuencia_valida CHECK ((frecuencia = ANY (ARRAY['mensual'::text, 'anual'::text])))
);

--
-- Name: TABLE serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON TABLE oficial.serie IS 'Una ficha del catálogo: qué se mide, cómo y de dónde. Copia de git';

--
-- Name: COLUMN serie.id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN serie.codigo; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.codigo IS 'Código único de la serie';

--
-- Name: COLUMN serie.indicador_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.indicador_id IS 'Indicador que mide (llave foránea)';

--
-- Name: COLUMN serie.fuente_productora_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.fuente_productora_id IS 'Quién produce el dato (llave foránea)';

--
-- Name: COLUMN serie.fuente_canal_id; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.fuente_canal_id IS 'Por dónde se descarga (llave foránea)';

--
-- Name: COLUMN serie.variante; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.variante IS 'Variante (anual, mensual, anio_corrido, tasa, conteo, nominal, real)';

--
-- Name: COLUMN serie.nombre; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.nombre IS 'Nombre para mostrar';

--
-- Name: COLUMN serie.unidad; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.unidad IS 'Unidad de medida';

--
-- Name: COLUMN serie.etiqueta_unidad; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.etiqueta_unidad IS 'Unidad como se muestra (%, personas, COP…)';

--
-- Name: COLUMN serie.frecuencia; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.frecuencia IS 'mensual o anual';

--
-- Name: COLUMN serie.geografia; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.geografia IS 'national o departamental';

--
-- Name: COLUMN serie.huella_contenido; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.huella_contenido IS 'Huella de la ficha del catálogo';

--
-- Name: COLUMN serie.aprobada; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.aprobada IS 'Si la ficha está aprobada: solo las aprobadas se publican';

--
-- Name: COLUMN serie.creado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN serie.actualizado_en; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON COLUMN oficial.serie.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: comunidad; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.comunidad (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nombre text NOT NULL,
    descripcion text NOT NULL,
    reglas text,
    privacidad text DEFAULT 'publica'::text NOT NULL,
    imagen text,
    creada_por uuid NOT NULL,
    total_integrantes integer DEFAULT 0 NOT NULL,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizada_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT comunidad_descripcion_valida CHECK (((length(TRIM(BOTH FROM descripcion)) >= 10) AND (length(TRIM(BOTH FROM descripcion)) <= 500))),
    CONSTRAINT comunidad_imagen_valida CHECK ((imagen ~ '^[0-9a-f]{32}\.webp$'::text)),
    CONSTRAINT comunidad_nombre_valido CHECK (((length(TRIM(BOTH FROM nombre)) >= 3) AND (length(TRIM(BOTH FROM nombre)) <= 60))),
    CONSTRAINT comunidad_privacidad_valida CHECK ((privacidad = ANY (ARRAY['publica'::text, 'privada'::text]))),
    CONSTRAINT comunidad_reglas_validas CHECK ((length(reglas) <= 2000)),
    CONSTRAINT comunidad_total_valido CHECK ((total_integrantes >= 0))
);

--
-- Name: TABLE comunidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.comunidad IS 'Comunidad temática; no cambia las reglas de verificación';

--
-- Name: COLUMN comunidad.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN comunidad.nombre; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.nombre IS 'Nombre único (sin importar mayúsculas), 3 a 60 caracteres';

--
-- Name: COLUMN comunidad.descripcion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.descripcion IS 'De qué trata';

--
-- Name: COLUMN comunidad.reglas; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.reglas IS 'Reglas de convivencia';

--
-- Name: COLUMN comunidad.privacidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.privacidad IS 'publica o privada';

--
-- Name: COLUMN comunidad.imagen; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.imagen IS 'Archivo de la imagen';

--
-- Name: COLUMN comunidad.creada_por; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.creada_por IS 'Quién la creó (llave foránea)';

--
-- Name: COLUMN comunidad.total_integrantes; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.total_integrantes IS 'Número de integrantes, mantenido por trigger';

--
-- Name: COLUMN comunidad.creada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN comunidad.actualizada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.comunidad.actualizada_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: publicacion; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.publicacion (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    autor_id uuid NOT NULL,
    texto text,
    responde_a_id uuid,
    comparte_id uuid,
    estado text DEFAULT 'visible'::text NOT NULL,
    total_respuestas integer DEFAULT 0 NOT NULL,
    total_compartidas integer DEFAULT 0 NOT NULL,
    total_reacciones integer DEFAULT 0 NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    comunidad_id uuid,
    fijada_en timestamp with time zone,
    CONSTRAINT publicacion_estado_valido CHECK ((estado = ANY (ARRAY['visible'::text, 'retirada_por_autor'::text, 'retirada_por_moderacion'::text]))),
    CONSTRAINT publicacion_fijada_en_comunidad CHECK (((fijada_en IS NULL) OR (comunidad_id IS NOT NULL))),
    CONSTRAINT publicacion_formato_valido CHECK ((length(texto) <= 1500)),
    CONSTRAINT publicacion_no_a_si_misma CHECK (((responde_a_id <> id) AND (comparte_id <> id))),
    CONSTRAINT publicacion_texto_o_compartida CHECK (((texto IS NOT NULL) OR (comparte_id IS NOT NULL))),
    CONSTRAINT publicacion_texto_valido CHECK (((length(TRIM(BOTH FROM util.texto_plano(texto))) >= 1) AND (length(TRIM(BOTH FROM util.texto_plano(texto))) <= 500))),
    CONSTRAINT publicacion_totales_positivos CHECK (((total_respuestas >= 0) AND (total_compartidas >= 0) AND (total_reacciones >= 0))),
    CONSTRAINT publicacion_un_solo_origen CHECK ((num_nonnulls(responde_a_id, comparte_id) <= 1))
);

--
-- Name: TABLE publicacion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.publicacion IS 'Opinión de un usuario. No se edita ni se borra: solo se retira (decisiones 6 y 11)';

--
-- Name: COLUMN publicacion.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN publicacion.autor_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.autor_id IS 'Quién la escribió (llave foránea)';

--
-- Name: COLUMN publicacion.texto; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.texto IS 'Texto de la opinión (hasta 500 caracteres visibles)';

--
-- Name: COLUMN publicacion.responde_a_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.responde_a_id IS 'Publicación a la que responde (llave foránea)';

--
-- Name: COLUMN publicacion.comparte_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.comparte_id IS 'Publicación que comparte (llave foránea)';

--
-- Name: COLUMN publicacion.estado; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.estado IS 'visible, retirada_por_autor o retirada_por_moderacion';

--
-- Name: COLUMN publicacion.total_respuestas; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.total_respuestas IS 'Desnormalizado a propósito (decisión 7); lo mantiene un trigger';

--
-- Name: COLUMN publicacion.total_compartidas; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.total_compartidas IS 'Veces que se compartió, mantenido por trigger';

--
-- Name: COLUMN publicacion.total_reacciones; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.total_reacciones IS 'Reacciones recibidas, mantenido por trigger';

--
-- Name: COLUMN publicacion.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN publicacion.actualizado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: COLUMN publicacion.comunidad_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.comunidad_id IS 'Comunidad donde se publicó (llave foránea)';

--
-- Name: COLUMN publicacion.fijada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion.fijada_en IS 'Cuándo la fijaron arriba en su comunidad';

--
-- Name: bitacora_comunidad; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.bitacora_comunidad (
    id bigint NOT NULL,
    comunidad_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    accion text NOT NULL,
    afectado_id uuid,
    publicacion_id uuid,
    motivo text,
    datos jsonb DEFAULT '{}'::jsonb NOT NULL,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT bitacora_comunidad_accion_valida CHECK ((accion = ANY (ARRAY['creada'::text, 'configurada'::text, 'ingreso'::text, 'salida'::text, 'solicitud_aceptada'::text, 'solicitud_rechazada'::text, 'papel_asignado'::text, 'expulsion'::text, 'publicacion_fijada'::text, 'publicacion_desfijada'::text, 'publicacion_retirada'::text])))
);

--
-- Name: TABLE bitacora_comunidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.bitacora_comunidad IS 'Registro de las acciones de administración y moderación. Solo inserción';

--
-- Name: COLUMN bitacora_comunidad.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN bitacora_comunidad.comunidad_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.comunidad_id IS 'Comunidad (llave foránea)';

--
-- Name: COLUMN bitacora_comunidad.actor_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.actor_id IS 'Quién hizo la acción (llave foránea)';

--
-- Name: COLUMN bitacora_comunidad.accion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.accion IS 'Qué hizo (creada, ingreso, expulsion, papel_asignado…)';

--
-- Name: COLUMN bitacora_comunidad.afectado_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.afectado_id IS 'A quién afectó (llave foránea)';

--
-- Name: COLUMN bitacora_comunidad.publicacion_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.publicacion_id IS 'Publicación afectada, si aplica (llave foránea)';

--
-- Name: COLUMN bitacora_comunidad.motivo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.motivo IS 'Por qué';

--
-- Name: COLUMN bitacora_comunidad.datos; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.datos IS 'Detalle en JSON';

--
-- Name: COLUMN bitacora_comunidad.creada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_comunidad.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: bitacora_comunidad_id_seq; Type: SEQUENCE; Schema: social; Owner: -
--

ALTER TABLE social.bitacora_comunidad ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME social.bitacora_comunidad_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: bitacora_figura; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.bitacora_figura (
    id bigint NOT NULL,
    figura_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    accion text NOT NULL,
    cambios jsonb DEFAULT '{}'::jsonb NOT NULL,
    motivo text,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT bitacora_figura_accion_valida CHECK ((accion = ANY (ARRAY['creada'::text, 'editada'::text, 'archivada'::text, 'reactivada'::text, 'foto'::text])))
);

--
-- Name: TABLE bitacora_figura; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.bitacora_figura IS 'Cambios de cada ficha de figura pública (antes y después). Solo inserción';

--
-- Name: COLUMN bitacora_figura.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN bitacora_figura.figura_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.figura_id IS 'Figura pública (llave foránea)';

--
-- Name: COLUMN bitacora_figura.actor_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.actor_id IS 'Quién hizo el cambio (llave foránea)';

--
-- Name: COLUMN bitacora_figura.accion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.accion IS 'creada, editada, archivada, reactivada o foto';

--
-- Name: COLUMN bitacora_figura.cambios; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.cambios IS 'Valores antes y después, en JSON';

--
-- Name: COLUMN bitacora_figura.motivo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.motivo IS 'Por qué';

--
-- Name: COLUMN bitacora_figura.creada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.bitacora_figura.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: bitacora_figura_id_seq; Type: SEQUENCE; Schema: social; Owner: -
--

ALTER TABLE social.bitacora_figura ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME social.bitacora_figura_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: cambio_rol; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.cambio_rol (
    id bigint NOT NULL,
    usuario_id uuid NOT NULL,
    rol_anterior text NOT NULL,
    rol_nuevo text NOT NULL,
    actor_id uuid,
    motivo text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT cambio_rol_es_cambio CHECK ((rol_anterior <> rol_nuevo)),
    CONSTRAINT cambio_rol_motivo_valido CHECK ((length(TRIM(BOTH FROM motivo)) >= 10)),
    CONSTRAINT cambio_rol_roles_validos CHECK (((rol_anterior = ANY (ARRAY['usuario'::text, 'verificador'::text, 'admin'::text])) AND (rol_nuevo = ANY (ARRAY['usuario'::text, 'verificador'::text, 'admin'::text]))))
);

--
-- Name: TABLE cambio_rol; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.cambio_rol IS 'Cambios de rol de cada cuenta: de qué a qué, quién lo decidió y por qué. Solo inserción';

--
-- Name: COLUMN cambio_rol.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN cambio_rol.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.usuario_id IS 'Cuenta cuyo rol cambió (llave foránea)';

--
-- Name: COLUMN cambio_rol.rol_anterior; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.rol_anterior IS 'Rol que tenía';

--
-- Name: COLUMN cambio_rol.rol_nuevo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.rol_nuevo IS 'Rol que recibe';

--
-- Name: COLUMN cambio_rol.actor_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.actor_id IS 'Administrador que lo decidió (vacío si fue desde la consola)';

--
-- Name: COLUMN cambio_rol.motivo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.motivo IS 'Por qué';

--
-- Name: COLUMN cambio_rol.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.cambio_rol.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: cambio_rol_id_seq; Type: SEQUENCE; Schema: social; Owner: -
--

ALTER TABLE social.cambio_rol ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME social.cambio_rol_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: declaracion; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.declaracion (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    figura_id uuid NOT NULL,
    texto text NOT NULL,
    dicha_el date NOT NULL,
    tipo text NOT NULL,
    url_fuente text NOT NULL,
    estado_promesa text,
    registrada_por uuid NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT declaracion_estado_promesa_valido CHECK ((estado_promesa = ANY (ARRAY['pendiente'::text, 'en_curso'::text, 'cumplida'::text, 'no_cumplida'::text]))),
    CONSTRAINT declaracion_estado_solo_en_promesa CHECK (((tipo = 'promesa'::text) = (estado_promesa IS NOT NULL))),
    CONSTRAINT declaracion_texto_valido CHECK ((length(TRIM(BOTH FROM texto)) >= 1)),
    CONSTRAINT declaracion_tipo_valido CHECK ((tipo = ANY (ARRAY['declaracion'::text, 'promesa'::text]))),
    CONSTRAINT declaracion_url_valida CHECK ((url_fuente ~ '^https?://'::text))
);

--
-- Name: TABLE declaracion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.declaracion IS 'Lo que dijo una figura pública, con su fuente. La registra un verificador o administrador';

--
-- Name: COLUMN declaracion.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN declaracion.figura_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.figura_id IS 'Figura pública que lo dijo (llave foránea)';

--
-- Name: COLUMN declaracion.texto; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.texto IS 'Lo que dijo, textual';

--
-- Name: COLUMN declaracion.dicha_el; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.dicha_el IS 'Cuándo lo dijo';

--
-- Name: COLUMN declaracion.tipo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.tipo IS 'declaracion o promesa';

--
-- Name: COLUMN declaracion.url_fuente; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.url_fuente IS 'Dónde quedó registrado';

--
-- Name: COLUMN declaracion.estado_promesa; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.estado_promesa IS 'pendiente, en_curso, cumplida o no_cumplida (solo para promesas)';

--
-- Name: COLUMN declaracion.registrada_por; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.registrada_por IS 'Verificador o administrador que la registró (llave foránea)';

--
-- Name: COLUMN declaracion.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: declaracion_etiqueta; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.declaracion_etiqueta (
    declaracion_id uuid NOT NULL,
    etiqueta_id uuid NOT NULL
);

--
-- Name: TABLE declaracion_etiqueta; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.declaracion_etiqueta IS 'Temas de una declaración, para mostrarla en la página de la tendencia (decisión 16)';

--
-- Name: COLUMN declaracion_etiqueta.declaracion_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion_etiqueta.declaracion_id IS 'Declaración (llave foránea)';

--
-- Name: COLUMN declaracion_etiqueta.etiqueta_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.declaracion_etiqueta.etiqueta_id IS 'Etiqueta (llave foránea)';

--
-- Name: entrega_evento; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.entrega_evento (
    evento_id bigint NOT NULL,
    consumidor text NOT NULL,
    entregado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT entrega_evento_consumidor_valido CHECK ((consumidor = ANY (ARRAY['grafo'::text, 'verificacion'::text])))
);

--
-- Name: TABLE entrega_evento; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.entrega_evento IS 'Qué consumidor ya procesó cada evento (decisión 18). Solo inserción';

--
-- Name: COLUMN entrega_evento.evento_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.entrega_evento.evento_id IS 'Evento del outbox que se entregó (llave foránea)';

--
-- Name: COLUMN entrega_evento.consumidor; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.entrega_evento.consumidor IS 'Servicio que lo procesó (grafo o verificación)';

--
-- Name: COLUMN entrega_evento.entregado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.entrega_evento.entregado_en IS 'Fecha y hora en que el consumidor lo procesó';

--
-- Name: usuario; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.usuario (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nombre_usuario text NOT NULL,
    nombre_visible text NOT NULL,
    correo text NOT NULL,
    clave_hash text NOT NULL,
    rol text DEFAULT 'usuario'::text NOT NULL,
    estado text DEFAULT 'activo'::text NOT NULL,
    biografia text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    foto text,
    CONSTRAINT usuario_biografia_valida CHECK ((length(biografia) <= 280)),
    CONSTRAINT usuario_clave_es_hash CHECK ((clave_hash ~ '^\$(2[aby]\$|argon2id\$)'::text)),
    CONSTRAINT usuario_correo_valido CHECK ((correo ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)),
    CONSTRAINT usuario_estado_valido CHECK ((estado = ANY (ARRAY['activo'::text, 'en_revision'::text, 'suspendido'::text, 'desactivada'::text]))),
    CONSTRAINT usuario_foto_valida CHECK ((foto ~ '^[0-9a-f]{32}\.webp$'::text)),
    CONSTRAINT usuario_nombre_usuario_valido CHECK ((nombre_usuario ~ '^[a-z0-9_]{3,30}$'::text)),
    CONSTRAINT usuario_nombre_visible_valido CHECK (((length(TRIM(BOTH FROM nombre_visible)) >= 1) AND (length(TRIM(BOTH FROM nombre_visible)) <= 60))),
    CONSTRAINT usuario_rol_valido CHECK ((rol = ANY (ARRAY['usuario'::text, 'verificador'::text, 'admin'::text])))
);

--
-- Name: TABLE usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.usuario IS 'Cuenta de la red. Nunca guarda la contraseña ni un lado político';

--
-- Name: COLUMN usuario.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN usuario.nombre_usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.nombre_usuario IS 'Nombre único (@), minúsculas, números y _';

--
-- Name: COLUMN usuario.nombre_visible; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.nombre_visible IS 'Nombre que se muestra';

--
-- Name: COLUMN usuario.correo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.correo IS 'Correo para entrar, único';

--
-- Name: COLUMN usuario.clave_hash; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.clave_hash IS 'Hash argon2id o bcrypt de la contraseña (nunca la contraseña)';

--
-- Name: COLUMN usuario.rol; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.rol IS 'usuario, verificador o admin; solo cambia con su procedimiento';

--
-- Name: COLUMN usuario.estado; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.estado IS 'activo, en_revision, suspendido o desactivada';

--
-- Name: COLUMN usuario.biografia; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.biografia IS 'Presentación corta (hasta 280 caracteres)';

--
-- Name: COLUMN usuario.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN usuario.actualizado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: COLUMN usuario.foto; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.usuario.foto IS 'Archivo de la foto';

--
-- Name: etiqueta; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.etiqueta (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nombre text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT etiqueta_nombre_valido CHECK ((nombre ~ '^[a-z0-9_áéíóúñü]{1,50}$'::text))
);

--
-- Name: TABLE etiqueta; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.etiqueta IS 'Hashtag, en minúsculas y sin el #';

--
-- Name: COLUMN etiqueta.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.etiqueta.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN etiqueta.nombre; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.etiqueta.nombre IS 'Etiqueta en minúsculas y sin el #, única';

--
-- Name: COLUMN etiqueta.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.etiqueta.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: evento_salida_id_seq; Type: SEQUENCE; Schema: social; Owner: -
--

ALTER TABLE social.evento_salida ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME social.evento_salida_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: figura_publica; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.figura_publica (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nombre_completo text NOT NULL,
    cargo text,
    partido text,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    url_fuente_cargo text,
    cargo_desde date,
    cargo_hasta date,
    url_fuente_partido text,
    foto text,
    estado text DEFAULT 'activa'::text NOT NULL,
    creada_por uuid,
    CONSTRAINT figura_publica_estado_valido CHECK ((estado = ANY (ARRAY['activa'::text, 'archivada'::text]))),
    CONSTRAINT figura_publica_foto_valida CHECK ((foto ~ '^[0-9a-f]{32}\.webp$'::text)),
    CONSTRAINT figura_publica_nombre_valido CHECK (((length(TRIM(BOTH FROM nombre_completo)) >= 3) AND (length(TRIM(BOTH FROM nombre_completo)) <= 120))),
    CONSTRAINT figura_publica_partido_con_fuente CHECK (((partido IS NULL) OR (url_fuente_partido IS NOT NULL))),
    CONSTRAINT figura_publica_periodo_valido CHECK (((cargo_hasta IS NULL) OR (cargo_desde IS NULL) OR (cargo_hasta >= cargo_desde))),
    CONSTRAINT figura_publica_url_cargo_valida CHECK ((url_fuente_cargo ~ '^https://'::text)),
    CONSTRAINT figura_publica_url_partido_valida CHECK ((url_fuente_partido ~ '^https://'::text))
);

--
-- Name: TABLE figura_publica; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.figura_publica IS 'Figuras públicas de la v1 (10 a 15). Solo a ellas se les guarda partido, porque es público';

--
-- Name: COLUMN figura_publica.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN figura_publica.nombre_completo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.nombre_completo IS 'Nombre completo, único sin tildes ni mayúsculas';

--
-- Name: COLUMN figura_publica.cargo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.cargo IS 'Cargo actual';

--
-- Name: COLUMN figura_publica.partido; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.partido IS 'Partido (dato público, solo para figuras públicas)';

--
-- Name: COLUMN figura_publica.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN figura_publica.actualizado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: COLUMN figura_publica.url_fuente_cargo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.url_fuente_cargo IS 'Fuente oficial del cargo';

--
-- Name: COLUMN figura_publica.cargo_desde; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.cargo_desde IS 'Desde cuándo ejerce el cargo';

--
-- Name: COLUMN figura_publica.cargo_hasta; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.cargo_hasta IS 'Hasta cuándo lo ejerció';

--
-- Name: COLUMN figura_publica.url_fuente_partido; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.url_fuente_partido IS 'Fuente del partido (obligatoria si hay partido)';

--
-- Name: COLUMN figura_publica.foto; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.foto IS 'Archivo de la foto';

--
-- Name: COLUMN figura_publica.estado; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.estado IS 'activa o archivada';

--
-- Name: COLUMN figura_publica.creada_por; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.figura_publica.creada_por IS 'Quién la registró (llave foránea)';

--
-- Name: integrante; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.integrante (
    comunidad_id uuid NOT NULL,
    usuario_id uuid NOT NULL,
    papel text DEFAULT 'integrante'::text NOT NULL,
    desde timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT integrante_papel_valido CHECK ((papel = ANY (ARRAY['integrante'::text, 'moderador'::text, 'gestor'::text, 'administrador'::text])))
);

--
-- Name: TABLE integrante; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.integrante IS 'Quién pertenece a qué comunidad y con qué papel';

--
-- Name: COLUMN integrante.comunidad_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.integrante.comunidad_id IS 'Comunidad (llave foránea)';

--
-- Name: COLUMN integrante.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.integrante.usuario_id IS 'Persona (llave foránea)';

--
-- Name: COLUMN integrante.papel; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.integrante.papel IS 'integrante, moderador, gestor o administrador';

--
-- Name: COLUMN integrante.desde; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.integrante.desde IS 'Desde cuándo pertenece';

--
-- Name: intento_acceso; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.intento_acceso (
    id bigint NOT NULL,
    correo text NOT NULL,
    origen text NOT NULL,
    exito boolean NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT intento_acceso_origen_es_huella CHECK ((origen ~ '^[0-9a-f]{64}$'::text))
);

--
-- Name: TABLE intento_acceso; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.intento_acceso IS 'Intentos de inicio de sesión, para limitar los fallos. Solo inserción';

--
-- Name: COLUMN intento_acceso.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.intento_acceso.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN intento_acceso.correo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.intento_acceso.correo IS 'Correo con el que se intentó entrar';

--
-- Name: COLUMN intento_acceso.origen; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.intento_acceso.origen IS 'Huella SHA-256 de la dirección de origen (no se guarda la IP)';

--
-- Name: COLUMN intento_acceso.exito; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.intento_acceso.exito IS 'Si entró';

--
-- Name: COLUMN intento_acceso.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.intento_acceso.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: intento_acceso_id_seq; Type: SEQUENCE; Schema: social; Owner: -
--

ALTER TABLE social.intento_acceso ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME social.intento_acceso_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: mencion_figura; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.mencion_figura (
    publicacion_id uuid NOT NULL,
    figura_id uuid NOT NULL
);

--
-- Name: TABLE mencion_figura; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.mencion_figura IS 'Figuras públicas mencionadas en una publicación';

--
-- Name: COLUMN mencion_figura.publicacion_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.mencion_figura.publicacion_id IS 'Publicación (llave foránea)';

--
-- Name: COLUMN mencion_figura.figura_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.mencion_figura.figura_id IS 'Figura mencionada (llave foránea)';

--
-- Name: mencion_usuario; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.mencion_usuario (
    publicacion_id uuid NOT NULL,
    usuario_id uuid NOT NULL
);

--
-- Name: TABLE mencion_usuario; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.mencion_usuario IS 'Personas mencionadas (@) en una publicación';

--
-- Name: COLUMN mencion_usuario.publicacion_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.mencion_usuario.publicacion_id IS 'Publicación (llave foránea)';

--
-- Name: COLUMN mencion_usuario.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.mencion_usuario.usuario_id IS 'Persona mencionada con @ (llave foránea)';

--
-- Name: nombre_anterior; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.nombre_anterior (
    nombre text NOT NULL,
    usuario_id uuid NOT NULL,
    usado_hasta timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT nombre_anterior_valido CHECK ((nombre ~ '^[a-z0-9_]{3,30}$'::text))
);

--
-- Name: TABLE nombre_anterior; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.nombre_anterior IS 'Nombres de usuario que alguien dejó de usar: siguen siendo suyos';

--
-- Name: COLUMN nombre_anterior.nombre; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.nombre_anterior.nombre IS 'Nombre de usuario que se dejó de usar (llave primaria)';

--
-- Name: COLUMN nombre_anterior.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.nombre_anterior.usuario_id IS 'Su dueño (llave foránea)';

--
-- Name: COLUMN nombre_anterior.usado_hasta; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.nombre_anterior.usado_hasta IS 'Cuándo lo cambió';

--
-- Name: seguimiento; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.seguimiento (
    seguidor_id uuid NOT NULL,
    seguido_id uuid NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT seguimiento_no_a_si_mismo CHECK ((seguidor_id <> seguido_id))
);

--
-- Name: TABLE seguimiento; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.seguimiento IS 'Relación N:M de usuario consigo mismo';

--
-- Name: COLUMN seguimiento.seguidor_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.seguimiento.seguidor_id IS 'Quién sigue (llave foránea)';

--
-- Name: COLUMN seguimiento.seguido_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.seguimiento.seguido_id IS 'A quién sigue (llave foránea)';

--
-- Name: COLUMN seguimiento.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.seguimiento.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: propuesta_figura; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.propuesta_figura (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    propuesta_por uuid NOT NULL,
    nombre_completo text NOT NULL,
    cargo text NOT NULL,
    url_fuente text NOT NULL,
    nota text,
    estado text DEFAULT 'pendiente'::text NOT NULL,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    resuelta_por uuid,
    resuelta_en timestamp with time zone,
    motivo text,
    figura_id uuid,
    CONSTRAINT propuesta_figura_aceptada_con_figura CHECK (((estado = 'aceptada'::text) = (figura_id IS NOT NULL))),
    CONSTRAINT propuesta_figura_cargo_valido CHECK (((length(TRIM(BOTH FROM cargo)) >= 2) AND (length(TRIM(BOTH FROM cargo)) <= 160))),
    CONSTRAINT propuesta_figura_estado_valido CHECK ((estado = ANY (ARRAY['pendiente'::text, 'aceptada'::text, 'rechazada'::text]))),
    CONSTRAINT propuesta_figura_nombre_valido CHECK (((length(TRIM(BOTH FROM nombre_completo)) >= 3) AND (length(TRIM(BOTH FROM nombre_completo)) <= 120))),
    CONSTRAINT propuesta_figura_nota_valida CHECK ((length(nota) <= 500)),
    CONSTRAINT propuesta_figura_resolucion_coherente CHECK (((estado = 'pendiente'::text) = (resuelta_en IS NULL))),
    CONSTRAINT propuesta_figura_url_valida CHECK ((url_fuente ~ '^https://'::text))
);

--
-- Name: TABLE propuesta_figura; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.propuesta_figura IS 'Figura sugerida por una persona, pendiente de revisión';

--
-- Name: COLUMN propuesta_figura.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN propuesta_figura.propuesta_por; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.propuesta_por IS 'Quién la propuso (llave foránea)';

--
-- Name: COLUMN propuesta_figura.nombre_completo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.nombre_completo IS 'Nombre propuesto';

--
-- Name: COLUMN propuesta_figura.cargo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.cargo IS 'Cargo propuesto';

--
-- Name: COLUMN propuesta_figura.url_fuente; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.url_fuente IS 'Fuente del cargo';

--
-- Name: COLUMN propuesta_figura.nota; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.nota IS 'Comentario de quien propone';

--
-- Name: COLUMN propuesta_figura.estado; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.estado IS 'pendiente, aceptada o rechazada';

--
-- Name: COLUMN propuesta_figura.creada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN propuesta_figura.resuelta_por; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.resuelta_por IS 'Quién la resolvió (llave foránea)';

--
-- Name: COLUMN propuesta_figura.resuelta_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.resuelta_en IS 'Cuándo se resolvió';

--
-- Name: COLUMN propuesta_figura.motivo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.motivo IS 'Por qué se aceptó o rechazó';

--
-- Name: COLUMN propuesta_figura.figura_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.propuesta_figura.figura_id IS 'Figura creada al aceptarla (llave foránea)';

--
-- Name: publicacion_etiqueta; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.publicacion_etiqueta (
    publicacion_id uuid NOT NULL,
    etiqueta_id uuid NOT NULL
);

--
-- Name: TABLE publicacion_etiqueta; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.publicacion_etiqueta IS 'Etiquetas (#) de cada publicación';

--
-- Name: COLUMN publicacion_etiqueta.publicacion_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion_etiqueta.publicacion_id IS 'Publicación (llave foránea)';

--
-- Name: COLUMN publicacion_etiqueta.etiqueta_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.publicacion_etiqueta.etiqueta_id IS 'Etiqueta (llave foránea)';

--
-- Name: reaccion; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.reaccion (
    publicacion_id uuid NOT NULL,
    usuario_id uuid NOT NULL,
    tipo text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT reaccion_tipo_valido CHECK ((tipo = ANY (ARRAY['me_gusta'::text, 'util'::text])))
);

--
-- Name: TABLE reaccion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.reaccion IS 'Me gusta o Útil de una persona sobre una publicación (una por persona)';

--
-- Name: COLUMN reaccion.publicacion_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.reaccion.publicacion_id IS 'Publicación (llave foránea)';

--
-- Name: COLUMN reaccion.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.reaccion.usuario_id IS 'Quién reacciona (llave foránea)';

--
-- Name: COLUMN reaccion.tipo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.reaccion.tipo IS 'me_gusta o util';

--
-- Name: COLUMN reaccion.creado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.reaccion.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN reaccion.actualizado_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.reaccion.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: sesion; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.sesion (
    jti uuid DEFAULT gen_random_uuid() NOT NULL,
    usuario_id uuid NOT NULL,
    agente text,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    vence_en timestamp with time zone NOT NULL,
    revocada_en timestamp with time zone,
    CONSTRAINT sesion_agente_valido CHECK ((length(agente) <= 300)),
    CONSTRAINT sesion_vence_despues CHECK ((vence_en > creada_en))
);

--
-- Name: TABLE sesion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.sesion IS 'Sesiones iniciadas. Solo cambia revocada_en, una vez (al cerrar sesión)';

--
-- Name: COLUMN sesion.jti; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.sesion.jti IS 'Identificador de la sesión (llave primaria), va dentro de la cookie firmada';

--
-- Name: COLUMN sesion.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.sesion.usuario_id IS 'Dueño de la sesión (llave foránea)';

--
-- Name: COLUMN sesion.agente; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.sesion.agente IS 'Navegador desde el que se inició';

--
-- Name: COLUMN sesion.creada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.sesion.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN sesion.vence_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.sesion.vence_en IS 'Cuándo vence';

--
-- Name: COLUMN sesion.revocada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.sesion.revocada_en IS 'Cuándo se cerró (vacío si sigue abierta)';

--
-- Name: solicitud_ingreso; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.solicitud_ingreso (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    comunidad_id uuid NOT NULL,
    usuario_id uuid NOT NULL,
    mensaje text,
    estado text DEFAULT 'pendiente'::text NOT NULL,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    resuelta_por uuid,
    resuelta_en timestamp with time zone,
    motivo text,
    CONSTRAINT solicitud_ingreso_estado_valido CHECK ((estado = ANY (ARRAY['pendiente'::text, 'aceptada'::text, 'rechazada'::text, 'retirada'::text]))),
    CONSTRAINT solicitud_ingreso_mensaje_valido CHECK ((length(mensaje) <= 280)),
    CONSTRAINT solicitud_ingreso_resolucion_coherente CHECK (((estado = 'pendiente'::text) = (resuelta_en IS NULL)))
);

--
-- Name: TABLE solicitud_ingreso; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.solicitud_ingreso IS 'Solicitud para entrar a una comunidad privada';

--
-- Name: COLUMN solicitud_ingreso.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN solicitud_ingreso.comunidad_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.comunidad_id IS 'Comunidad privada (llave foránea)';

--
-- Name: COLUMN solicitud_ingreso.usuario_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.usuario_id IS 'Quién pide entrar (llave foránea)';

--
-- Name: COLUMN solicitud_ingreso.mensaje; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.mensaje IS 'Mensaje de quien pide entrar';

--
-- Name: COLUMN solicitud_ingreso.estado; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.estado IS 'pendiente, aceptada, rechazada o retirada';

--
-- Name: COLUMN solicitud_ingreso.creada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN solicitud_ingreso.resuelta_por; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.resuelta_por IS 'Quién la resolvió (llave foránea)';

--
-- Name: COLUMN solicitud_ingreso.resuelta_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.resuelta_en IS 'Cuándo se resolvió';

--
-- Name: COLUMN solicitud_ingreso.motivo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.solicitud_ingreso.motivo IS 'Por qué';

--
-- Name: tendencia; Type: TABLE; Schema: social; Owner: -
--

CREATE TABLE social.tendencia (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ventana_inicio timestamp with time zone NOT NULL,
    ventana_fin timestamp with time zone NOT NULL,
    etiqueta_id uuid NOT NULL,
    total_publicaciones integer NOT NULL,
    total_autores integer NOT NULL,
    diversidad numeric NOT NULL,
    puntaje numeric NOT NULL,
    posicion smallint NOT NULL,
    calculada_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT tendencia_diversidad_valida CHECK (((diversidad >= (0)::numeric) AND (diversidad <= (1)::numeric))),
    CONSTRAINT tendencia_minimo_tres_autores CHECK ((total_autores >= 3)),
    CONSTRAINT tendencia_posicion_valida CHECK ((posicion >= 1)),
    CONSTRAINT tendencia_ventana_valida CHECK ((ventana_fin > ventana_inicio))
);

--
-- Name: TABLE tendencia; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON TABLE social.tendencia IS 'Tendencias de cada ventana de tiempo; la historia queda guardada. Solo inserción';

--
-- Name: COLUMN tendencia.id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN tendencia.ventana_inicio; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.ventana_inicio IS 'Inicio de la ventana de tiempo';

--
-- Name: COLUMN tendencia.ventana_fin; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.ventana_fin IS 'Fin de la ventana de tiempo';

--
-- Name: COLUMN tendencia.etiqueta_id; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.etiqueta_id IS 'Etiqueta en tendencia (llave foránea)';

--
-- Name: COLUMN tendencia.total_publicaciones; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.total_publicaciones IS 'Publicaciones con la etiqueta en la ventana';

--
-- Name: COLUMN tendencia.total_autores; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.total_autores IS 'Personas distintas que la usaron (mínimo 3)';

--
-- Name: COLUMN tendencia.diversidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.diversidad IS 'Qué tan poco se siguen entre sí esas personas (0 a 1), calculado en el grafo';

--
-- Name: COLUMN tendencia.puntaje; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.puntaje IS 'Puntaje con el que se ordena';

--
-- Name: COLUMN tendencia.posicion; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.posicion IS 'Lugar en la lista';

--
-- Name: COLUMN tendencia.calculada_en; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON COLUMN social.tendencia.calculada_en IS 'Cuándo se calculó';

--
-- Name: articulo; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.articulo (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    medio_id uuid NOT NULL,
    url text NOT NULL,
    titulo text NOT NULL,
    resumen text,
    texto text,
    publicado_en timestamp with time zone NOT NULL,
    huella text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT articulo_titulo_valido CHECK ((length(TRIM(BOTH FROM titulo)) >= 1)),
    CONSTRAINT articulo_url_valida CHECK ((url ~ '^https?://'::text))
);

--
-- Name: TABLE articulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.articulo IS 'Artículo de un medio. Solo inserción';

--
-- Name: COLUMN articulo.id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN articulo.medio_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.medio_id IS 'Medio que lo publicó (llave foránea)';

--
-- Name: COLUMN articulo.url; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.url IS 'Dirección del artículo, única';

--
-- Name: COLUMN articulo.titulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.titulo IS 'Título';

--
-- Name: COLUMN articulo.resumen; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.resumen IS 'Resumen que publica el medio';

--
-- Name: COLUMN articulo.texto; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.texto IS 'Texto, si el canal lo trae';

--
-- Name: COLUMN articulo.publicado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.publicado_en IS 'Cuándo se publicó';

--
-- Name: COLUMN articulo.huella; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.huella IS 'Huella para no guardar el mismo artículo dos veces';

--
-- Name: COLUMN articulo.creado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.articulo.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: medio; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.medio (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nombre text NOT NULL,
    url_sitio text NOT NULL,
    canal text NOT NULL,
    url_canal text NOT NULL,
    habilitado boolean DEFAULT true NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    actualizado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT medio_canal_valido CHECK ((canal = ANY (ARRAY['rss'::text, 'gdelt'::text]))),
    CONSTRAINT medio_urls_validas CHECK (((url_sitio ~ '^https?://'::text) AND (url_canal ~ '^https?://'::text)))
);

--
-- Name: TABLE medio; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.medio IS 'Medios de noticias registrados, con su canal (RSS o GDELT)';

--
-- Name: COLUMN medio.id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN medio.nombre; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.nombre IS 'Nombre del medio, único';

--
-- Name: COLUMN medio.url_sitio; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.url_sitio IS 'Sitio web';

--
-- Name: COLUMN medio.canal; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.canal IS 'rss o gdelt';

--
-- Name: COLUMN medio.url_canal; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.url_canal IS 'Dirección del canal';

--
-- Name: COLUMN medio.habilitado; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.habilitado IS 'Si se leen sus noticias';

--
-- Name: COLUMN medio.creado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN medio.actualizado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.medio.actualizado_en IS 'Fecha y hora del último cambio (la pone un trigger)';

--
-- Name: tema; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.tema (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ventana_inicio timestamp with time zone NOT NULL,
    ventana_fin timestamp with time zone NOT NULL,
    titulo text NOT NULL,
    etiqueta text NOT NULL,
    total_articulos integer NOT NULL,
    total_medios integer NOT NULL,
    posicion smallint NOT NULL,
    trabajo_ia_id uuid,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT tema_etiqueta_valida CHECK ((etiqueta ~ '^[a-z_áéíóúñü]{2,50}$'::text)),
    CONSTRAINT tema_minimo_tres_medios CHECK ((total_medios >= 3)),
    CONSTRAINT tema_posicion_valida CHECK (((posicion >= 1) AND (posicion <= 7))),
    CONSTRAINT tema_titulo_sin_cifras CHECK (((titulo !~ '[0-9]'::text) AND ((length(TRIM(BOTH FROM titulo)) >= 3) AND (length(TRIM(BOTH FROM titulo)) <= 120)))),
    CONSTRAINT tema_totales_coherentes CHECK ((total_articulos >= total_medios)),
    CONSTRAINT tema_ventana_valida CHECK ((ventana_fin > ventana_inicio))
);

--
-- Name: TABLE tema; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.tema IS 'Tema del día de una ventana. Lo agrupa la IA; los conteos y el orden los pone la base. Solo inserción';

--
-- Name: COLUMN tema.id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN tema.ventana_inicio; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.ventana_inicio IS 'Inicio de la ventana de noticias';

--
-- Name: COLUMN tema.ventana_fin; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.ventana_fin IS 'Fin de la ventana de noticias';

--
-- Name: COLUMN tema.titulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.titulo IS 'Título del tema (sin cifras, lo exige un CHECK)';

--
-- Name: COLUMN tema.etiqueta; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.etiqueta IS 'Etiqueta corta';

--
-- Name: COLUMN tema.total_articulos; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.total_articulos IS 'Artículos del tema, los cuenta la base';

--
-- Name: COLUMN tema.total_medios; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.total_medios IS 'Medios distintos que lo cubren, los cuenta la base';

--
-- Name: COLUMN tema.posicion; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.posicion IS 'Orden en la lista, lo pone la base';

--
-- Name: COLUMN tema.trabajo_ia_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.trabajo_ia_id IS 'Trabajo de IA que agrupó los artículos';

--
-- Name: COLUMN tema.creado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: tema_articulo; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.tema_articulo (
    tema_id uuid NOT NULL,
    articulo_id uuid NOT NULL
);

--
-- Name: TABLE tema_articulo; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.tema_articulo IS 'Artículos que forman cada tema del día';

--
-- Name: COLUMN tema_articulo.tema_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema_articulo.tema_id IS 'Tema (llave foránea)';

--
-- Name: COLUMN tema_articulo.articulo_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.tema_articulo.articulo_id IS 'Artículo (llave foránea)';

--
-- Name: declaracion_reportada; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.declaracion_reportada (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    articulo_id uuid NOT NULL,
    actor text NOT NULL,
    figura_id uuid,
    texto_citado text NOT NULL,
    trabajo_ia_id uuid,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT declaracion_reportada_actor_valido CHECK (((length(TRIM(BOTH FROM actor)) >= 2) AND (length(TRIM(BOTH FROM actor)) <= 120))),
    CONSTRAINT declaracion_reportada_cita_valida CHECK (((length(TRIM(BOTH FROM texto_citado)) >= 5) AND (length(TRIM(BOTH FROM texto_citado)) <= 1000))),
    CONSTRAINT declaracion_reportada_con_cifras CHECK ((cardinality(util.cifras_en_texto(texto_citado)) > 0))
);

--
-- Name: TABLE declaracion_reportada; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.declaracion_reportada IS 'Declaración con cifras como la reporta un medio, con la cita exacta. Solo inserción';

--
-- Name: COLUMN declaracion_reportada.id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN declaracion_reportada.articulo_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.articulo_id IS 'Artículo donde aparece (llave foránea)';

--
-- Name: COLUMN declaracion_reportada.actor; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.actor IS 'Quién lo dijo, como lo nombra el medio';

--
-- Name: COLUMN declaracion_reportada.figura_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.figura_id IS 'Figura pública, si se reconoce (llave foránea)';

--
-- Name: COLUMN declaracion_reportada.texto_citado; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.texto_citado IS 'Cita exacta con al menos una cifra; un trigger exige que esté en el artículo';

--
-- Name: COLUMN declaracion_reportada.trabajo_ia_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.trabajo_ia_id IS 'Trabajo de IA que la extrajo';

--
-- Name: COLUMN declaracion_reportada.creado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.declaracion_reportada.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: entrega_evento; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.entrega_evento (
    evento_id bigint NOT NULL,
    consumidor text NOT NULL,
    entregado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT entrega_evento_consumidor_valido CHECK ((consumidor = ANY (ARRAY['grafo'::text, 'verificacion'::text])))
);

--
-- Name: TABLE entrega_evento; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.entrega_evento IS 'Qué consumidor ya procesó cada evento del outbox de temas';

--
-- Name: COLUMN entrega_evento.evento_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.entrega_evento.evento_id IS 'Evento del outbox que se entregó (llave foránea)';

--
-- Name: COLUMN entrega_evento.consumidor; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.entrega_evento.consumidor IS 'Servicio que lo procesó (grafo o verificación)';

--
-- Name: COLUMN entrega_evento.entregado_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.entrega_evento.entregado_en IS 'Fecha y hora en que el consumidor lo procesó';

--
-- Name: evento_salida_id_seq; Type: SEQUENCE; Schema: temas; Owner: -
--

ALTER TABLE temas.evento_salida ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME temas.evento_salida_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: imagen_tema; Type: TABLE; Schema: temas; Owner: -
--

CREATE TABLE temas.imagen_tema (
    tema_id uuid NOT NULL,
    consulta text NOT NULL,
    proveedor_id text,
    url text,
    autor text,
    url_autor text,
    url_foto text,
    color text,
    buscada_en timestamp with time zone DEFAULT now() NOT NULL,
    version text NOT NULL,
    CONSTRAINT imagen_tema_color CHECK ((color ~ '^#[0-9a-fA-F]{6}$'::text)),
    CONSTRAINT imagen_tema_credito CHECK ((((url IS NULL) = (autor IS NULL)) AND ((url IS NULL) = (url_foto IS NULL)))),
    CONSTRAINT imagen_tema_enlaces CHECK (((url_autor ~ '^https://unsplash\.com/'::text) AND (url_foto ~ '^https://unsplash\.com/'::text))),
    CONSTRAINT imagen_tema_url_unsplash CHECK ((url ~ '^https://images\.unsplash\.com/'::text)),
    CONSTRAINT imagen_tema_version_valida CHECK ((version ~ '^[a-z]+-[0-9]+$'::text))
);

--
-- Name: TABLE imagen_tema; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON TABLE temas.imagen_tema IS 'Imagen de Unsplash de un tema del día, con su crédito; fila sin url si no se encontró. Solo inserción';

--
-- Name: COLUMN imagen_tema.tema_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.tema_id IS 'Tema del día (llave foránea)';

--
-- Name: COLUMN imagen_tema.consulta; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.consulta IS 'Palabras con las que se buscó la imagen';

--
-- Name: COLUMN imagen_tema.proveedor_id; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.proveedor_id IS 'Identificador de la foto en Unsplash';

--
-- Name: COLUMN imagen_tema.url; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.url IS 'Dirección de la imagen (vacía si no se encontró)';

--
-- Name: COLUMN imagen_tema.autor; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.autor IS 'Autor de la foto, para el crédito';

--
-- Name: COLUMN imagen_tema.url_autor; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.url_autor IS 'Perfil del autor';

--
-- Name: COLUMN imagen_tema.url_foto; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.url_foto IS 'Página de la foto';

--
-- Name: COLUMN imagen_tema.color; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.color IS 'Color dominante, para mostrar mientras carga';

--
-- Name: COLUMN imagen_tema.buscada_en; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.buscada_en IS 'Cuándo se buscó';

--
-- Name: COLUMN imagen_tema.version; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON COLUMN temas.imagen_tema.version IS 'Versión de la búsqueda';

--
-- Name: afirmacion; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.afirmacion (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    publicacion_id uuid,
    declaracion_id uuid,
    declaracion_reportada_id uuid,
    posicion smallint NOT NULL,
    texto_citado text NOT NULL,
    codigo_indicador text,
    variante text,
    periodo_desde text,
    periodo_hasta text,
    territorio text,
    valor_dicho numeric,
    unidad_dicha text,
    comparacion text,
    confianza_extraccion numeric NOT NULL,
    trabajo_ia_id uuid,
    estado text DEFAULT 'extraida'::text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    trabajo_ia_2_id uuid,
    consenso text,
    direccion text,
    fragmento_enlace_id uuid,
    CONSTRAINT afirmacion_comparacion_valida CHECK ((comparacion = ANY (ARRAY['nivel'::text, 'variacion_porcentual'::text, 'variacion_puntos'::text]))),
    CONSTRAINT afirmacion_confianza_valida CHECK (((confianza_extraccion >= (0)::numeric) AND (confianza_extraccion <= (1)::numeric))),
    CONSTRAINT afirmacion_consenso_valido CHECK ((consenso = ANY (ARRAY['coinciden'::text, 'difieren'::text]))),
    CONSTRAINT afirmacion_difieren_en_revision CHECK (((consenso IS DISTINCT FROM 'difieren'::text) OR (estado <> 'extraida'::text))),
    CONSTRAINT afirmacion_direccion_valida CHECK ((direccion = ANY (ARRAY['sube'::text, 'baja'::text]))),
    CONSTRAINT afirmacion_estado_valido CHECK ((estado = ANY (ARRAY['extraida'::text, 'no_verificable'::text, 'verificada'::text, 'requiere_revision'::text]))),
    CONSTRAINT afirmacion_indicador_valido CHECK ((codigo_indicador = ANY (ARRAY['inflation'::text, 'unemployment'::text, 'minimum_wage'::text, 'public_debt'::text, 'homicides'::text, 'theft'::text, 'extortion'::text, 'kidnapping'::text]))),
    CONSTRAINT afirmacion_periodos_validos CHECK (((periodo_desde ~ '^\d{4}(-\d{2}(-\d{2})?)?$'::text) AND (periodo_hasta ~ '^\d{4}(-\d{2}(-\d{2})?)?$'::text) AND (periodo_desde <= periodo_hasta))),
    CONSTRAINT afirmacion_posicion_valida CHECK ((posicion >= 1)),
    CONSTRAINT afirmacion_un_solo_origen CHECK ((num_nonnulls(publicacion_id, declaracion_id, declaracion_reportada_id, fragmento_enlace_id) = 1)),
    CONSTRAINT afirmacion_variante_valida CHECK ((variante = ANY (ARRAY['anual'::text, 'mensual'::text, 'anio_corrido'::text, 'tasa'::text, 'conteo'::text, 'nominal'::text, 'real'::text])))
);

--
-- Name: TABLE afirmacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.afirmacion IS 'Cifra de una publicación o declaración sobre los 8 indicadores. Solo cambia su estado';

--
-- Name: COLUMN afirmacion.id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN afirmacion.publicacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.publicacion_id IS 'Publicación de donde sale la cifra (una de las cuatro fuentes posibles)';

--
-- Name: COLUMN afirmacion.declaracion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.declaracion_id IS 'Declaración de una figura pública de donde sale';

--
-- Name: COLUMN afirmacion.declaracion_reportada_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.declaracion_reportada_id IS 'Declaración reportada por un medio de donde sale';

--
-- Name: COLUMN afirmacion.posicion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.posicion IS 'Orden de la cifra dentro del texto';

--
-- Name: COLUMN afirmacion.texto_citado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.texto_citado IS 'Fragmento exacto del texto con la cifra';

--
-- Name: COLUMN afirmacion.codigo_indicador; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.codigo_indicador IS 'Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping)';

--
-- Name: COLUMN afirmacion.variante; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.variante IS 'Variante del indicador (anual, mensual, tasa, conteo…)';

--
-- Name: COLUMN afirmacion.periodo_desde; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.periodo_desde IS 'Primer periodo al que se refiere';

--
-- Name: COLUMN afirmacion.periodo_hasta; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.periodo_hasta IS 'Último periodo al que se refiere';

--
-- Name: COLUMN afirmacion.territorio; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.territorio IS 'national o código del departamento';

--
-- Name: COLUMN afirmacion.valor_dicho; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.valor_dicho IS 'El número que dijo el texto';

--
-- Name: COLUMN afirmacion.unidad_dicha; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.unidad_dicha IS 'La unidad que dijo el texto';

--
-- Name: COLUMN afirmacion.comparacion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.comparacion IS 'nivel, variacion_porcentual o variacion_puntos';

--
-- Name: COLUMN afirmacion.confianza_extraccion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.confianza_extraccion IS 'Confianza de la lectura (0 a 1)';

--
-- Name: COLUMN afirmacion.trabajo_ia_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.trabajo_ia_id IS 'Primera lectura de IA';

--
-- Name: COLUMN afirmacion.estado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.estado IS 'extraida, no_verificable, verificada o requiere_revision';

--
-- Name: COLUMN afirmacion.creado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: COLUMN afirmacion.trabajo_ia_2_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.trabajo_ia_2_id IS 'Segunda lectura de IA (otro proveedor)';

--
-- Name: COLUMN afirmacion.consenso; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.consenso IS 'Resultado de comparar las dos lecturas (decisión 26)';

--
-- Name: COLUMN afirmacion.direccion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.direccion IS 'Si el texto dice que el indicador subió o bajó; nulo si no lo dice';

--
-- Name: COLUMN afirmacion.fragmento_enlace_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.afirmacion.fragmento_enlace_id IS 'Fragmento de un enlace analizado de donde sale';

--
-- Name: consejo; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.consejo (
    origen text NOT NULL,
    referencia text NOT NULL,
    para_entenderlo text NOT NULL,
    pasos text[] NOT NULL,
    CONSTRAINT consejo_breve CHECK (((length(para_entenderlo) >= 20) AND (length(para_entenderlo) <= 400))),
    CONSTRAINT consejo_origen_valido CHECK ((origen = ANY (ARRAY['motivo'::text, 'prueba'::text, 'conclusion'::text, 'estado'::text, 'general'::text]))),
    CONSTRAINT consejo_pasos_validos CHECK ((((cardinality(pasos) >= 1) AND (cardinality(pasos) <= 4)) AND (array_position(pasos, NULL::text) IS NULL))),
    CONSTRAINT consejo_sin_cifras CHECK ((para_entenderlo !~ '[0-9]'::text))
);

--
-- Name: TABLE consejo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.consejo IS 'Consejos de lectura por motivo, trampa, conclusión o estado; neutrales y sin cifras';

--
-- Name: COLUMN consejo.origen; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consejo.origen IS 'Qué lo dispara: motivo, prueba, conclusion, estado o general';

--
-- Name: COLUMN consejo.referencia; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consejo.referencia IS 'Código del motivo, prueba, conclusión o estado';

--
-- Name: COLUMN consejo.para_entenderlo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consejo.para_entenderlo IS 'Explicación neutral';

--
-- Name: COLUMN consejo.pasos; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consejo.pasos IS 'Pasos para comprobarlo por cuenta propia';

--
-- Name: consulta_externa; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.consulta_externa (
    afirmacion_id uuid NOT NULL,
    consultada_en timestamp with time zone DEFAULT now() NOT NULL,
    total smallint NOT NULL,
    CONSTRAINT consulta_externa_total_valido CHECK (((total >= 0) AND (total <= 3)))
);

--
-- Name: TABLE consulta_externa; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.consulta_externa IS 'Consultas a verificaciones de otros medios (sin su calificación), una por afirmación';

--
-- Name: COLUMN consulta_externa.afirmacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consulta_externa.afirmacion_id IS 'Afirmación consultada (llave primaria y foránea)';

--
-- Name: COLUMN consulta_externa.consultada_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consulta_externa.consultada_en IS 'Cuándo se consultó';

--
-- Name: COLUMN consulta_externa.total; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.consulta_externa.total IS 'Verificaciones de otros medios encontradas';

--
-- Name: enlace; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.enlace (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    url text,
    dominio text,
    titulo text,
    sitio text,
    autor_declarado text,
    publicado_declarado text,
    fecha_referencia date NOT NULL,
    huella text NOT NULL,
    solicitado_por uuid NOT NULL,
    estado text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT enlace_dominio_con_url CHECK (((url IS NULL) = (dominio IS NULL))),
    CONSTRAINT enlace_estado_valido CHECK ((estado = ANY (ARRAY['con_cifras'::text, 'sin_cifras'::text]))),
    CONSTRAINT enlace_huella_valida CHECK ((huella ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT enlace_metadatos_cortos CHECK (((length(titulo) <= 300) AND (length(sitio) <= 120) AND (length(autor_declarado) <= 200) AND (length(publicado_declarado) <= 40))),
    CONSTRAINT enlace_url_valida CHECK (((url ~ '^https?://'::text) AND (length(url) <= 2000)))
);

--
-- Name: TABLE enlace; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.enlace IS 'Enlace o texto pegado que alguien pidió analizar: solo metadatos declarados y huella, nunca el cuerpo. Solo inserción';

--
-- Name: COLUMN enlace.id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN enlace.url; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.url IS 'Dirección analizada';

--
-- Name: COLUMN enlace.dominio; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.dominio IS 'Dominio del sitio';

--
-- Name: COLUMN enlace.titulo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.titulo IS 'Título declarado por la página';

--
-- Name: COLUMN enlace.sitio; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.sitio IS 'Nombre del sitio';

--
-- Name: COLUMN enlace.autor_declarado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.autor_declarado IS 'Autor que declara la página';

--
-- Name: COLUMN enlace.publicado_declarado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.publicado_declarado IS 'Fecha que declara la página';

--
-- Name: COLUMN enlace.fecha_referencia; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.fecha_referencia IS 'Fecha que se usa para buscar el dato oficial';

--
-- Name: COLUMN enlace.huella; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.huella IS 'Huella del contenido (el cuerpo no se guarda)';

--
-- Name: COLUMN enlace.solicitado_por; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.solicitado_por IS 'Quién pidió el análisis (llave foránea)';

--
-- Name: COLUMN enlace.estado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.estado IS 'con_cifras o sin_cifras';

--
-- Name: COLUMN enlace.creado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.enlace.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: entrega_evento; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.entrega_evento (
    evento_id bigint NOT NULL,
    consumidor text NOT NULL,
    entregado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT entrega_evento_consumidor_valido CHECK ((consumidor = ANY (ARRAY['grafo'::text, 'verificacion'::text])))
);

--
-- Name: TABLE entrega_evento; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.entrega_evento IS 'Qué consumidor ya procesó cada evento del outbox de verificación';

--
-- Name: COLUMN entrega_evento.evento_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.entrega_evento.evento_id IS 'Evento del outbox que se entregó (llave foránea)';

--
-- Name: COLUMN entrega_evento.consumidor; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.entrega_evento.consumidor IS 'Servicio que lo procesó (grafo o verificación)';

--
-- Name: COLUMN entrega_evento.entregado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.entrega_evento.entregado_en IS 'Fecha y hora en que el consumidor lo procesó';

--
-- Name: evento_salida_id_seq; Type: SEQUENCE; Schema: verificacion; Owner: -
--

ALTER TABLE verificacion.evento_salida ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME verificacion.evento_salida_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

--
-- Name: evidencia; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.evidencia (
    verificacion_id uuid NOT NULL,
    observacion_id uuid NOT NULL,
    rol text NOT NULL,
    CONSTRAINT evidencia_rol_valido CHECK ((rol = ANY (ARRAY['citada'::text, 'completa'::text, 'contraste'::text])))
);

--
-- Name: TABLE evidencia; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.evidencia IS 'Observaciones oficiales que respaldan una verificación. Solo inserción';

--
-- Name: COLUMN evidencia.verificacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evidencia.verificacion_id IS 'Verificación (llave foránea)';

--
-- Name: COLUMN evidencia.observacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evidencia.observacion_id IS 'Observación oficial usada';

--
-- Name: COLUMN evidencia.rol; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.evidencia.rol IS 'citada, completa o contraste';

--
-- Name: fragmento_enlace; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.fragmento_enlace (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    enlace_id uuid NOT NULL,
    posicion smallint NOT NULL,
    texto text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT fragmento_enlace_con_cifras CHECK ((cardinality(util.cifras_en_texto(texto)) > 0)),
    CONSTRAINT fragmento_enlace_corto CHECK (((length(TRIM(BOTH FROM texto)) >= 5) AND (length(TRIM(BOTH FROM texto)) <= 600))),
    CONSTRAINT fragmento_enlace_posicion_valida CHECK (((posicion >= 1) AND (posicion <= 20)))
);

--
-- Name: TABLE fragmento_enlace; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.fragmento_enlace IS 'Cita corta con cifras de un enlace analizado: el único texto que se guarda. Solo inserción';

--
-- Name: COLUMN fragmento_enlace.id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.fragmento_enlace.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN fragmento_enlace.enlace_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.fragmento_enlace.enlace_id IS 'Enlace (llave foránea)';

--
-- Name: COLUMN fragmento_enlace.posicion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.fragmento_enlace.posicion IS 'Orden dentro del enlace';

--
-- Name: COLUMN fragmento_enlace.texto; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.fragmento_enlace.texto IS 'Cita corta con cifras';

--
-- Name: COLUMN fragmento_enlace.creado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.fragmento_enlace.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: guia_redactada; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.guia_redactada (
    afirmacion_id uuid NOT NULL,
    version_prompt text NOT NULL,
    texto text NOT NULL,
    trabajo_ia_id uuid NOT NULL,
    trabajo_juez_id uuid,
    neutral boolean,
    motivo_juez text,
    creada_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT guia_redactada_breve CHECK (((length(texto) >= 40) AND (length(texto) <= 700))),
    CONSTRAINT guia_redactada_juez_completo CHECK (((neutral IS NULL) OR (trabajo_juez_id IS NOT NULL))),
    CONSTRAINT guia_redactada_sin_cifras CHECK ((texto !~ '[0-9]'::text)),
    CONSTRAINT guia_redactada_sin_juicios CHECK ((texto !~* '(mentir|mentira|falso|falsa|enga[ñn]|manipul|propaganda|desinform|miente)'::text))
);

--
-- Name: TABLE guia_redactada; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.guia_redactada IS 'Guía redactada por IA a partir de las reglas; solo se publica si el juez la consideró neutral. Solo inserción';

--
-- Name: COLUMN guia_redactada.afirmacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.afirmacion_id IS 'Afirmación (llave foránea)';

--
-- Name: COLUMN guia_redactada.version_prompt; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.version_prompt IS 'Versión del prompt';

--
-- Name: COLUMN guia_redactada.texto; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.texto IS 'Guía redactada';

--
-- Name: COLUMN guia_redactada.trabajo_ia_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.trabajo_ia_id IS 'Trabajo que la redactó';

--
-- Name: COLUMN guia_redactada.trabajo_juez_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.trabajo_juez_id IS 'Trabajo que juzgó su neutralidad';

--
-- Name: COLUMN guia_redactada.neutral; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.neutral IS 'Si el juez la consideró neutral (solo así se publica)';

--
-- Name: COLUMN guia_redactada.motivo_juez; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.motivo_juez IS 'Explicación del juez';

--
-- Name: COLUMN guia_redactada.creada_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.guia_redactada.creada_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: motivo_sin_dato; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.motivo_sin_dato (
    codigo text NOT NULL,
    descripcion text NOT NULL,
    CONSTRAINT motivo_sin_dato_codigo_valido CHECK ((codigo ~ '^[a-z_]{3,40}$'::text))
);

--
-- Name: TABLE motivo_sin_dato; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.motivo_sin_dato IS 'Por qué el motor no encontró un dato comparable (lo decide el motor de reglas)';

--
-- Name: COLUMN motivo_sin_dato.codigo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.motivo_sin_dato.codigo IS 'Código del motivo (llave primaria)';

--
-- Name: COLUMN motivo_sin_dato.descripcion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.motivo_sin_dato.descripcion IS 'Explicación para mostrar';

--
-- Name: palabra_clave; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.palabra_clave (
    codigo_indicador text NOT NULL,
    palabra text NOT NULL,
    CONSTRAINT palabra_clave_indicador_valido CHECK ((codigo_indicador = ANY (ARRAY['inflation'::text, 'unemployment'::text, 'minimum_wage'::text, 'public_debt'::text, 'homicides'::text, 'theft'::text, 'extortion'::text, 'kidnapping'::text]))),
    CONSTRAINT palabra_clave_minusculas CHECK (((palabra = lower(palabra)) AND (length(palabra) >= 3)))
);

--
-- Name: TABLE palabra_clave; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.palabra_clave IS 'Palabras de los 8 indicadores para el filtro previo sin IA';

--
-- Name: COLUMN palabra_clave.codigo_indicador; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.palabra_clave.codigo_indicador IS 'Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping)';

--
-- Name: COLUMN palabra_clave.palabra; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.palabra_clave.palabra IS 'Palabra que delata el indicador en un texto';

--
-- Name: procesamiento; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.procesamiento (
    origen_tipo text NOT NULL,
    origen_id uuid NOT NULL,
    resultado text NOT NULL,
    procesado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT procesamiento_origen_valido CHECK ((origen_tipo = ANY (ARRAY['publicacion'::text, 'declaracion'::text, 'declaracion_reportada'::text, 'fragmento_enlace'::text]))),
    CONSTRAINT procesamiento_resultado_valido CHECK ((resultado = ANY (ARRAY['sin_cifras'::text, 'sin_afirmaciones'::text, 'con_afirmaciones'::text, 'fallido'::text])))
);

--
-- Name: TABLE procesamiento; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.procesamiento IS 'Resultado de pasar un texto por el filtro previo y la extracción';

--
-- Name: COLUMN procesamiento.origen_tipo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.procesamiento.origen_tipo IS 'publicacion, declaracion, declaracion_reportada o fragmento_enlace';

--
-- Name: COLUMN procesamiento.origen_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.procesamiento.origen_id IS 'Identificador del texto procesado';

--
-- Name: COLUMN procesamiento.resultado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.procesamiento.resultado IS 'sin_cifras, sin_afirmaciones, con_afirmaciones o fallido';

--
-- Name: COLUMN procesamiento.procesado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.procesamiento.procesado_en IS 'Cuándo se procesó';

--
-- Name: prompt_vigente; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.prompt_vigente (
    tipo text NOT NULL,
    version text NOT NULL,
    desde timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT prompt_vigente_version_valida CHECK ((version ~ (('^'::text || tipo) || '\.v[0-9]+$'::text)))
);

--
-- Name: TABLE prompt_vigente; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.prompt_vigente IS 'Versión de cada prompt cuya salida se publica';

--
-- Name: COLUMN prompt_vigente.tipo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.prompt_vigente.tipo IS 'Tipo de prompt (llave primaria)';

--
-- Name: COLUMN prompt_vigente.version; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.prompt_vigente.version IS 'Versión vigente (tipo.vN)';

--
-- Name: COLUMN prompt_vigente.desde; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.prompt_vigente.desde IS 'Desde cuándo';

--
-- Name: prueba_robustez; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.prueba_robustez (
    codigo text NOT NULL,
    nombre text NOT NULL,
    descripcion text NOT NULL,
    CONSTRAINT prueba_robustez_codigo_valido CHECK ((codigo ~ '^[a-z_]{3,40}$'::text))
);

--
-- Name: TABLE prueba_robustez; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.prueba_robustez IS 'Pruebas que se aplican a cada afirmación para encontrar brechas de contexto';

--
-- Name: COLUMN prueba_robustez.codigo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.prueba_robustez.codigo IS 'Código de la prueba (llave primaria)';

--
-- Name: COLUMN prueba_robustez.nombre; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.prueba_robustez.nombre IS 'Nombre corto';

--
-- Name: COLUMN prueba_robustez.descripcion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.prueba_robustez.descripcion IS 'Qué revisa';

--
-- Name: resultado_prueba; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.resultado_prueba (
    verificacion_id uuid NOT NULL,
    codigo_prueba text NOT NULL,
    resultado text NOT NULL,
    detalle text,
    CONSTRAINT resultado_prueba_resultado_valido CHECK ((resultado = ANY (ARRAY['sin_brecha'::text, 'con_brecha'::text, 'no_aplica'::text])))
);

--
-- Name: TABLE resultado_prueba; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.resultado_prueba IS 'Resultado de cada prueba de robustez en una verificación. Solo inserción';

--
-- Name: COLUMN resultado_prueba.verificacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.resultado_prueba.verificacion_id IS 'Verificación (llave foránea)';

--
-- Name: COLUMN resultado_prueba.codigo_prueba; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.resultado_prueba.codigo_prueba IS 'Prueba aplicada (llave foránea)';

--
-- Name: COLUMN resultado_prueba.resultado; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.resultado_prueba.resultado IS 'sin_brecha, con_brecha o no_aplica';

--
-- Name: COLUMN resultado_prueba.detalle; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.resultado_prueba.detalle IS 'Detalle del resultado';

--
-- Name: revision_humana; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.revision_humana (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    verificacion_id uuid NOT NULL,
    revisor_id uuid NOT NULL,
    decision text NOT NULL,
    motivo text NOT NULL,
    creado_en timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT revision_humana_decision_valida CHECK ((decision = ANY (ARRAY['confirmada'::text, 'corregida'::text]))),
    CONSTRAINT revision_humana_motivo_valido CHECK ((length(TRIM(BOTH FROM motivo)) >= 3))
);

--
-- Name: TABLE revision_humana; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.revision_humana IS 'Revisión de una verificación por un verificador. Solo inserción';

--
-- Name: COLUMN revision_humana.id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.revision_humana.id IS 'Identificador de la fila (llave primaria)';

--
-- Name: COLUMN revision_humana.verificacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.revision_humana.verificacion_id IS 'Verificación revisada (llave foránea)';

--
-- Name: COLUMN revision_humana.revisor_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.revision_humana.revisor_id IS 'Verificador (debe tener ese rol)';

--
-- Name: COLUMN revision_humana.decision; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.revision_humana.decision IS 'confirmada o corregida';

--
-- Name: COLUMN revision_humana.motivo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.revision_humana.motivo IS 'Por qué';

--
-- Name: COLUMN revision_humana.creado_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.revision_humana.creado_en IS 'Fecha y hora en que se creó la fila';

--
-- Name: verificacion_externa; Type: TABLE; Schema: verificacion; Owner: -
--

CREATE TABLE verificacion.verificacion_externa (
    afirmacion_id uuid NOT NULL,
    posicion smallint NOT NULL,
    medio text NOT NULL,
    titulo text NOT NULL,
    url text NOT NULL,
    publicada_en date,
    CONSTRAINT verificacion_externa_posicion_valida CHECK (((posicion >= 1) AND (posicion <= 3))),
    CONSTRAINT verificacion_externa_textos CHECK ((((length(medio) >= 2) AND (length(medio) <= 120)) AND ((length(titulo) >= 3) AND (length(titulo) <= 300)))),
    CONSTRAINT verificacion_externa_url_valida CHECK ((url ~ '^https://'::text))
);

--
-- Name: TABLE verificacion_externa; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON TABLE verificacion.verificacion_externa IS 'Verificación relacionada publicada por otro medio: medio, título y enlace; nunca su calificación';

--
-- Name: COLUMN verificacion_externa.afirmacion_id; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion_externa.afirmacion_id IS 'Afirmación (llave foránea)';

--
-- Name: COLUMN verificacion_externa.posicion; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion_externa.posicion IS 'Orden';

--
-- Name: COLUMN verificacion_externa.medio; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion_externa.medio IS 'Medio que la publicó';

--
-- Name: COLUMN verificacion_externa.titulo; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion_externa.titulo IS 'Título';

--
-- Name: COLUMN verificacion_externa.url; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion_externa.url IS 'Enlace';

--
-- Name: COLUMN verificacion_externa.publicada_en; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON COLUMN verificacion.verificacion_externa.publicada_en IS 'Cuándo se publicó';

--
-- Name: credencial credencial_pkey; Type: CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.credencial
    ADD CONSTRAINT credencial_pkey PRIMARY KEY (alias);

--
-- Name: intento intento_pkey; Type: CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.intento
    ADD CONSTRAINT intento_pkey PRIMARY KEY (trabajo_id, numero);

--
-- Name: trabajo trabajo_pkey; Type: CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.trabajo
    ADD CONSTRAINT trabajo_pkey PRIMARY KEY (id);

--
-- Name: alerta alerta_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.alerta
    ADD CONSTRAINT alerta_pkey PRIMARY KEY (id);

--
-- Name: aprobacion_serie aprobacion_serie_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.aprobacion_serie
    ADD CONSTRAINT aprobacion_serie_pkey PRIMARY KEY (id);

--
-- Name: aprobacion_serie aprobacion_serie_unica; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.aprobacion_serie
    ADD CONSTRAINT aprobacion_serie_unica UNIQUE NULLS NOT DISTINCT (serie_id, estado, huella_contenido, aprobada_por, aprobada_el);

--
-- Name: archivo_evidencia archivo_evidencia_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.archivo_evidencia
    ADD CONSTRAINT archivo_evidencia_pkey PRIMARY KEY (id);

--
-- Name: archivo_evidencia archivo_evidencia_unico; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.archivo_evidencia
    ADD CONSTRAINT archivo_evidencia_unico UNIQUE (manifiesto, fuente, sha256, descargado_en);

--
-- Name: archivo_original archivo_original_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.archivo_original
    ADD CONSTRAINT archivo_original_pkey PRIMARY KEY (id);

--
-- Name: brecha_contexto brecha_contexto_codigo_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.brecha_contexto
    ADD CONSTRAINT brecha_contexto_codigo_key UNIQUE (codigo);

--
-- Name: brecha_contexto brecha_contexto_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.brecha_contexto
    ADD CONSTRAINT brecha_contexto_pkey PRIMARY KEY (id);

--
-- Name: comparacion_contraste comparacion_contraste_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.comparacion_contraste
    ADD CONSTRAINT comparacion_contraste_pkey PRIMARY KEY (id);

--
-- Name: consulta_fuente consulta_fuente_indicador_orden_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.consulta_fuente
    ADD CONSTRAINT consulta_fuente_indicador_orden_key UNIQUE (codigo_indicador, orden);

--
-- Name: consulta_fuente consulta_fuente_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.consulta_fuente
    ADD CONSTRAINT consulta_fuente_pkey PRIMARY KEY (id);

--
-- Name: descarga descarga_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.descarga
    ADD CONSTRAINT descarga_pkey PRIMARY KEY (id);

--
-- Name: diferencia_version diferencia_version_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.diferencia_version
    ADD CONSTRAINT diferencia_version_pkey PRIMARY KEY (id);

--
-- Name: diferencia_version diferencia_version_unica; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.diferencia_version
    ADD CONSTRAINT diferencia_version_unica UNIQUE (serie_id, periodo, nivel, fuente);

--
-- Name: evento_alerta evento_alerta_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.evento_alerta
    ADD CONSTRAINT evento_alerta_pkey PRIMARY KEY (id);

--
-- Name: fuente fuente_codigo_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.fuente
    ADD CONSTRAINT fuente_codigo_key UNIQUE (codigo);

--
-- Name: fuente fuente_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.fuente
    ADD CONSTRAINT fuente_pkey PRIMARY KEY (id);

--
-- Name: indicador indicador_codigo_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.indicador
    ADD CONSTRAINT indicador_codigo_key UNIQUE (codigo);

--
-- Name: indicador indicador_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.indicador
    ADD CONSTRAINT indicador_pkey PRIMARY KEY (id);

--
-- Name: nota_serie nota_serie_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.nota_serie
    ADD CONSTRAINT nota_serie_pkey PRIMARY KEY (id);

--
-- Name: nota_serie nota_serie_serie_id_clave_nota_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.nota_serie
    ADD CONSTRAINT nota_serie_serie_id_clave_nota_key UNIQUE (serie_id, clave_nota);

--
-- Name: observacion observacion_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.observacion
    ADD CONSTRAINT observacion_pkey PRIMARY KEY (id);

--
-- Name: observacion observacion_secuencia_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.observacion
    ADD CONSTRAINT observacion_secuencia_key UNIQUE (secuencia);

--
-- Name: serie serie_codigo_key; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.serie
    ADD CONSTRAINT serie_codigo_key UNIQUE (codigo);

--
-- Name: serie serie_pkey; Type: CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.serie
    ADD CONSTRAINT serie_pkey PRIMARY KEY (id);

--
-- Name: bitacora_comunidad bitacora_comunidad_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.bitacora_comunidad
    ADD CONSTRAINT bitacora_comunidad_pkey PRIMARY KEY (id);

--
-- Name: bitacora_figura bitacora_figura_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.bitacora_figura
    ADD CONSTRAINT bitacora_figura_pkey PRIMARY KEY (id);

--
-- Name: cambio_rol cambio_rol_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.cambio_rol
    ADD CONSTRAINT cambio_rol_pkey PRIMARY KEY (id);

--
-- Name: comunidad comunidad_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.comunidad
    ADD CONSTRAINT comunidad_pkey PRIMARY KEY (id);

--
-- Name: declaracion_etiqueta declaracion_etiqueta_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.declaracion_etiqueta
    ADD CONSTRAINT declaracion_etiqueta_pkey PRIMARY KEY (declaracion_id, etiqueta_id);

--
-- Name: declaracion declaracion_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.declaracion
    ADD CONSTRAINT declaracion_pkey PRIMARY KEY (id);

--
-- Name: entrega_evento entrega_evento_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.entrega_evento
    ADD CONSTRAINT entrega_evento_pkey PRIMARY KEY (evento_id, consumidor);

--
-- Name: etiqueta etiqueta_nombre_key; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.etiqueta
    ADD CONSTRAINT etiqueta_nombre_key UNIQUE (nombre);

--
-- Name: etiqueta etiqueta_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.etiqueta
    ADD CONSTRAINT etiqueta_pkey PRIMARY KEY (id);

--
-- Name: evento_salida evento_salida_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.evento_salida
    ADD CONSTRAINT evento_salida_pkey PRIMARY KEY (id);

--
-- Name: figura_publica figura_publica_nombre_completo_key; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.figura_publica
    ADD CONSTRAINT figura_publica_nombre_completo_key UNIQUE (nombre_completo);

--
-- Name: figura_publica figura_publica_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.figura_publica
    ADD CONSTRAINT figura_publica_pkey PRIMARY KEY (id);

--
-- Name: integrante integrante_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.integrante
    ADD CONSTRAINT integrante_pkey PRIMARY KEY (comunidad_id, usuario_id);

--
-- Name: intento_acceso intento_acceso_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.intento_acceso
    ADD CONSTRAINT intento_acceso_pkey PRIMARY KEY (id);

--
-- Name: mencion_figura mencion_figura_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.mencion_figura
    ADD CONSTRAINT mencion_figura_pkey PRIMARY KEY (publicacion_id, figura_id);

--
-- Name: mencion_usuario mencion_usuario_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.mencion_usuario
    ADD CONSTRAINT mencion_usuario_pkey PRIMARY KEY (publicacion_id, usuario_id);

--
-- Name: nombre_anterior nombre_anterior_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.nombre_anterior
    ADD CONSTRAINT nombre_anterior_pkey PRIMARY KEY (nombre);

--
-- Name: propuesta_figura propuesta_figura_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.propuesta_figura
    ADD CONSTRAINT propuesta_figura_pkey PRIMARY KEY (id);

--
-- Name: publicacion_etiqueta publicacion_etiqueta_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion_etiqueta
    ADD CONSTRAINT publicacion_etiqueta_pkey PRIMARY KEY (publicacion_id, etiqueta_id);

--
-- Name: publicacion publicacion_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion
    ADD CONSTRAINT publicacion_pkey PRIMARY KEY (id);

--
-- Name: reaccion reaccion_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.reaccion
    ADD CONSTRAINT reaccion_pkey PRIMARY KEY (publicacion_id, usuario_id);

--
-- Name: seguimiento seguimiento_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.seguimiento
    ADD CONSTRAINT seguimiento_pkey PRIMARY KEY (seguidor_id, seguido_id);

--
-- Name: sesion sesion_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.sesion
    ADD CONSTRAINT sesion_pkey PRIMARY KEY (jti);

--
-- Name: solicitud_ingreso solicitud_ingreso_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.solicitud_ingreso
    ADD CONSTRAINT solicitud_ingreso_pkey PRIMARY KEY (id);

--
-- Name: tendencia tendencia_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.tendencia
    ADD CONSTRAINT tendencia_pkey PRIMARY KEY (id);

--
-- Name: tendencia tendencia_ventana_etiqueta_key; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.tendencia
    ADD CONSTRAINT tendencia_ventana_etiqueta_key UNIQUE (ventana_inicio, ventana_fin, etiqueta_id);

--
-- Name: tendencia tendencia_ventana_posicion_key; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.tendencia
    ADD CONSTRAINT tendencia_ventana_posicion_key UNIQUE (ventana_inicio, ventana_fin, posicion);

--
-- Name: usuario usuario_correo_key; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.usuario
    ADD CONSTRAINT usuario_correo_key UNIQUE (correo);

--
-- Name: usuario usuario_nombre_usuario_key; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.usuario
    ADD CONSTRAINT usuario_nombre_usuario_key UNIQUE (nombre_usuario);

--
-- Name: usuario usuario_pkey; Type: CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.usuario
    ADD CONSTRAINT usuario_pkey PRIMARY KEY (id);

--
-- Name: articulo articulo_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.articulo
    ADD CONSTRAINT articulo_pkey PRIMARY KEY (id);

--
-- Name: articulo articulo_url_key; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.articulo
    ADD CONSTRAINT articulo_url_key UNIQUE (url);

--
-- Name: declaracion_reportada declaracion_reportada_cita_key; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.declaracion_reportada
    ADD CONSTRAINT declaracion_reportada_cita_key UNIQUE (articulo_id, texto_citado);

--
-- Name: declaracion_reportada declaracion_reportada_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.declaracion_reportada
    ADD CONSTRAINT declaracion_reportada_pkey PRIMARY KEY (id);

--
-- Name: entrega_evento entrega_evento_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.entrega_evento
    ADD CONSTRAINT entrega_evento_pkey PRIMARY KEY (evento_id, consumidor);

--
-- Name: evento_salida evento_salida_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.evento_salida
    ADD CONSTRAINT evento_salida_pkey PRIMARY KEY (id);

--
-- Name: imagen_tema imagen_tema_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.imagen_tema
    ADD CONSTRAINT imagen_tema_pkey PRIMARY KEY (tema_id, version);

--
-- Name: medio medio_nombre_key; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.medio
    ADD CONSTRAINT medio_nombre_key UNIQUE (nombre);

--
-- Name: medio medio_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.medio
    ADD CONSTRAINT medio_pkey PRIMARY KEY (id);

--
-- Name: tema_articulo tema_articulo_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.tema_articulo
    ADD CONSTRAINT tema_articulo_pkey PRIMARY KEY (tema_id, articulo_id);

--
-- Name: tema tema_pkey; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.tema
    ADD CONSTRAINT tema_pkey PRIMARY KEY (id);

--
-- Name: tema tema_ventana_posicion_key; Type: CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.tema
    ADD CONSTRAINT tema_ventana_posicion_key UNIQUE (ventana_inicio, ventana_fin, posicion);

--
-- Name: afirmacion afirmacion_declaracion_posicion_key; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.afirmacion
    ADD CONSTRAINT afirmacion_declaracion_posicion_key UNIQUE (declaracion_id, posicion);

--
-- Name: afirmacion afirmacion_fragmento_posicion_key; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.afirmacion
    ADD CONSTRAINT afirmacion_fragmento_posicion_key UNIQUE (fragmento_enlace_id, posicion);

--
-- Name: afirmacion afirmacion_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.afirmacion
    ADD CONSTRAINT afirmacion_pkey PRIMARY KEY (id);

--
-- Name: afirmacion afirmacion_publicacion_posicion_key; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.afirmacion
    ADD CONSTRAINT afirmacion_publicacion_posicion_key UNIQUE (publicacion_id, posicion);

--
-- Name: afirmacion afirmacion_reportada_posicion_key; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.afirmacion
    ADD CONSTRAINT afirmacion_reportada_posicion_key UNIQUE (declaracion_reportada_id, posicion);

--
-- Name: consejo consejo_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.consejo
    ADD CONSTRAINT consejo_pkey PRIMARY KEY (origen, referencia);

--
-- Name: consulta_externa consulta_externa_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.consulta_externa
    ADD CONSTRAINT consulta_externa_pkey PRIMARY KEY (afirmacion_id);

--
-- Name: enlace enlace_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.enlace
    ADD CONSTRAINT enlace_pkey PRIMARY KEY (id);

--
-- Name: entrega_evento entrega_evento_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.entrega_evento
    ADD CONSTRAINT entrega_evento_pkey PRIMARY KEY (evento_id, consumidor);

--
-- Name: evento_salida evento_salida_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.evento_salida
    ADD CONSTRAINT evento_salida_pkey PRIMARY KEY (id);

--
-- Name: evidencia evidencia_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.evidencia
    ADD CONSTRAINT evidencia_pkey PRIMARY KEY (verificacion_id, observacion_id);

--
-- Name: fragmento_enlace fragmento_enlace_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.fragmento_enlace
    ADD CONSTRAINT fragmento_enlace_pkey PRIMARY KEY (id);

--
-- Name: fragmento_enlace fragmento_enlace_posicion_key; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.fragmento_enlace
    ADD CONSTRAINT fragmento_enlace_posicion_key UNIQUE (enlace_id, posicion);

--
-- Name: guia_redactada guia_redactada_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.guia_redactada
    ADD CONSTRAINT guia_redactada_pkey PRIMARY KEY (afirmacion_id, version_prompt);

--
-- Name: motivo_sin_dato motivo_sin_dato_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.motivo_sin_dato
    ADD CONSTRAINT motivo_sin_dato_pkey PRIMARY KEY (codigo);

--
-- Name: palabra_clave palabra_clave_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.palabra_clave
    ADD CONSTRAINT palabra_clave_pkey PRIMARY KEY (codigo_indicador, palabra);

--
-- Name: procesamiento procesamiento_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.procesamiento
    ADD CONSTRAINT procesamiento_pkey PRIMARY KEY (origen_tipo, origen_id);

--
-- Name: prompt_vigente prompt_vigente_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.prompt_vigente
    ADD CONSTRAINT prompt_vigente_pkey PRIMARY KEY (tipo);

--
-- Name: prueba_robustez prueba_robustez_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.prueba_robustez
    ADD CONSTRAINT prueba_robustez_pkey PRIMARY KEY (codigo);

--
-- Name: resultado_prueba resultado_prueba_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.resultado_prueba
    ADD CONSTRAINT resultado_prueba_pkey PRIMARY KEY (verificacion_id, codigo_prueba);

--
-- Name: revision_humana revision_humana_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.revision_humana
    ADD CONSTRAINT revision_humana_pkey PRIMARY KEY (id);

--
-- Name: verificacion verificacion_afirmacion_version_key; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.verificacion
    ADD CONSTRAINT verificacion_afirmacion_version_key UNIQUE (afirmacion_id, version);

--
-- Name: verificacion_externa verificacion_externa_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.verificacion_externa
    ADD CONSTRAINT verificacion_externa_pkey PRIMARY KEY (afirmacion_id, posicion);

--
-- Name: verificacion verificacion_pkey; Type: CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.verificacion
    ADD CONSTRAINT verificacion_pkey PRIMARY KEY (id);

--
-- Name: intento_credencial_idx; Type: INDEX; Schema: ia; Owner: -
--

CREATE INDEX intento_credencial_idx ON ia.intento USING btree (credencial_alias, iniciado_en DESC);

--
-- Name: trabajo_cola_idx; Type: INDEX; Schema: ia; Owner: -
--

CREATE INDEX trabajo_cola_idx ON ia.trabajo USING btree (proximo_intento_en) WHERE (estado = ANY (ARRAY['en_cola'::text, 'en_curso'::text]));

--
-- Name: trabajo_pendiente_unico_idx; Type: INDEX; Schema: ia; Owner: -
--

CREATE UNIQUE INDEX trabajo_pendiente_unico_idx ON ia.trabajo USING btree (tipo, version_prompt, COALESCE(proveedor, ''::text), huella_entrada) WHERE (estado = ANY (ARRAY['en_cola'::text, 'en_curso'::text]));

--
-- Name: trabajo_resultado_unico_idx; Type: INDEX; Schema: ia; Owner: -
--

CREATE UNIQUE INDEX trabajo_resultado_unico_idx ON ia.trabajo USING btree (tipo, version_prompt, COALESCE(proveedor, ''::text), huella_entrada) WHERE (estado = 'terminado'::text);

--
-- Name: alerta_observacion_id_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX alerta_observacion_id_idx ON oficial.alerta USING btree (observacion_id);

--
-- Name: alerta_una_abierta_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE UNIQUE INDEX alerta_una_abierta_idx ON oficial.alerta USING btree (serie_id, periodo, territorio, tipo, valor) NULLS NOT DISTINCT WHERE (estado = 'abierta'::text);

--
-- Name: archivo_original_descarga_id_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX archivo_original_descarga_id_idx ON oficial.archivo_original USING btree (descarga_id);

--
-- Name: comparacion_contraste_observacion_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX comparacion_contraste_observacion_idx ON oficial.comparacion_contraste USING btree (observacion_id);

--
-- Name: descarga_serie_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX descarga_serie_idx ON oficial.descarga USING btree (serie_id, descargado_en);

--
-- Name: evento_alerta_alerta_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX evento_alerta_alerta_idx ON oficial.evento_alerta USING btree (alerta_id, creado_en);

--
-- Name: observacion_descarga_id_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX observacion_descarga_id_idx ON oficial.observacion USING btree (descarga_id);

--
-- Name: observacion_vigente_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX observacion_vigente_idx ON oficial.observacion USING btree (serie_id, periodo, territorio, secuencia DESC);

--
-- Name: serie_fuente_canal_id_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX serie_fuente_canal_id_idx ON oficial.serie USING btree (fuente_canal_id);

--
-- Name: serie_fuente_productora_id_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX serie_fuente_productora_id_idx ON oficial.serie USING btree (fuente_productora_id);

--
-- Name: serie_indicador_id_idx; Type: INDEX; Schema: oficial; Owner: -
--

CREATE INDEX serie_indicador_id_idx ON oficial.serie USING btree (indicador_id);

--
-- Name: bitacora_comunidad_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX bitacora_comunidad_idx ON social.bitacora_comunidad USING btree (comunidad_id, id DESC);

--
-- Name: bitacora_figura_actor_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX bitacora_figura_actor_id_idx ON social.bitacora_figura USING btree (actor_id);

--
-- Name: bitacora_figura_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX bitacora_figura_idx ON social.bitacora_figura USING btree (figura_id, id DESC);

--
-- Name: cambio_rol_actor_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX cambio_rol_actor_id_idx ON social.cambio_rol USING btree (actor_id);

--
-- Name: cambio_rol_usuario_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX cambio_rol_usuario_idx ON social.cambio_rol USING btree (usuario_id, id DESC);

--
-- Name: comunidad_creada_por_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX comunidad_creada_por_idx ON social.comunidad USING btree (creada_por);

--
-- Name: comunidad_nombre_key; Type: INDEX; Schema: social; Owner: -
--

CREATE UNIQUE INDEX comunidad_nombre_key ON social.comunidad USING btree (lower(TRIM(BOTH FROM nombre)));

--
-- Name: comunidad_nombre_trgm; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX comunidad_nombre_trgm ON social.comunidad USING gin (lower(nombre) util.gin_trgm_ops);

--
-- Name: declaracion_etiqueta_etiqueta_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX declaracion_etiqueta_etiqueta_idx ON social.declaracion_etiqueta USING btree (etiqueta_id);

--
-- Name: declaracion_figura_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX declaracion_figura_idx ON social.declaracion USING btree (figura_id, dicha_el DESC);

--
-- Name: declaracion_registrada_por_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX declaracion_registrada_por_idx ON social.declaracion USING btree (registrada_por);

--
-- Name: evento_salida_tipo_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX evento_salida_tipo_idx ON social.evento_salida USING btree (tipo_evento, id);

--
-- Name: figura_publica_creada_por_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX figura_publica_creada_por_idx ON social.figura_publica USING btree (creada_por);

--
-- Name: figura_publica_nombre_comparable_key; Type: INDEX; Schema: social; Owner: -
--

CREATE UNIQUE INDEX figura_publica_nombre_comparable_key ON social.figura_publica USING btree (util.nombre_comparable(nombre_completo));

--
-- Name: figura_publica_nombre_trgm; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX figura_publica_nombre_trgm ON social.figura_publica USING gin (util.nombre_comparable(nombre_completo) util.gin_trgm_ops);

--
-- Name: integrante_usuario_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX integrante_usuario_idx ON social.integrante USING btree (usuario_id);

--
-- Name: intento_acceso_correo_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX intento_acceso_correo_idx ON social.intento_acceso USING btree (correo, creado_en DESC);

--
-- Name: intento_acceso_origen_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX intento_acceso_origen_idx ON social.intento_acceso USING btree (origen, creado_en DESC);

--
-- Name: mencion_figura_figura_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX mencion_figura_figura_id_idx ON social.mencion_figura USING btree (figura_id);

--
-- Name: mencion_usuario_usuario_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX mencion_usuario_usuario_id_idx ON social.mencion_usuario USING btree (usuario_id);

--
-- Name: nombre_anterior_usuario_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX nombre_anterior_usuario_idx ON social.nombre_anterior USING btree (usuario_id, usado_hasta DESC);

--
-- Name: propuesta_figura_figura_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX propuesta_figura_figura_id_idx ON social.propuesta_figura USING btree (figura_id);

--
-- Name: propuesta_figura_pendiente_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX propuesta_figura_pendiente_idx ON social.propuesta_figura USING btree (creada_en) WHERE (estado = 'pendiente'::text);

--
-- Name: propuesta_figura_propuesta_por_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX propuesta_figura_propuesta_por_idx ON social.propuesta_figura USING btree (propuesta_por);

--
-- Name: propuesta_figura_resuelta_por_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX propuesta_figura_resuelta_por_idx ON social.propuesta_figura USING btree (resuelta_por);

--
-- Name: publicacion_autor_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX publicacion_autor_idx ON social.publicacion USING btree (autor_id, creado_en DESC);

--
-- Name: publicacion_comparte_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX publicacion_comparte_idx ON social.publicacion USING btree (comparte_id);

--
-- Name: publicacion_comunidad_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX publicacion_comunidad_idx ON social.publicacion USING btree (comunidad_id, creado_en DESC) WHERE (comunidad_id IS NOT NULL);

--
-- Name: publicacion_etiqueta_etiqueta_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX publicacion_etiqueta_etiqueta_idx ON social.publicacion_etiqueta USING btree (etiqueta_id);

--
-- Name: publicacion_reciente_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX publicacion_reciente_idx ON social.publicacion USING btree (creado_en DESC);

--
-- Name: publicacion_responde_a_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX publicacion_responde_a_idx ON social.publicacion USING btree (responde_a_id, creado_en);

--
-- Name: publicacion_una_compartida_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE UNIQUE INDEX publicacion_una_compartida_idx ON social.publicacion USING btree (autor_id, comparte_id) WHERE ((texto IS NULL) AND (estado = 'visible'::text));

--
-- Name: INDEX publicacion_una_compartida_idx; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON INDEX social.publicacion_una_compartida_idx IS 'Una sola compartida sin comentario, visible, por persona y publicación (retirarla permite compartir otra vez)';

--
-- Name: reaccion_usuario_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX reaccion_usuario_idx ON social.reaccion USING btree (usuario_id);

--
-- Name: seguimiento_seguido_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX seguimiento_seguido_idx ON social.seguimiento USING btree (seguido_id);

--
-- Name: sesion_usuario_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX sesion_usuario_idx ON social.sesion USING btree (usuario_id) WHERE (revocada_en IS NULL);

--
-- Name: solicitud_ingreso_pendiente_key; Type: INDEX; Schema: social; Owner: -
--

CREATE UNIQUE INDEX solicitud_ingreso_pendiente_key ON social.solicitud_ingreso USING btree (comunidad_id, usuario_id) WHERE (estado = 'pendiente'::text);

--
-- Name: solicitud_ingreso_resuelta_por_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX solicitud_ingreso_resuelta_por_idx ON social.solicitud_ingreso USING btree (resuelta_por);

--
-- Name: solicitud_ingreso_usuario_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX solicitud_ingreso_usuario_id_idx ON social.solicitud_ingreso USING btree (usuario_id);

--
-- Name: tendencia_etiqueta_id_idx; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX tendencia_etiqueta_id_idx ON social.tendencia USING btree (etiqueta_id);

--
-- Name: usuario_nombre_usuario_trgm; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX usuario_nombre_usuario_trgm ON social.usuario USING gin (nombre_usuario util.gin_trgm_ops);

--
-- Name: usuario_nombre_visible_trgm; Type: INDEX; Schema: social; Owner: -
--

CREATE INDEX usuario_nombre_visible_trgm ON social.usuario USING gin (lower(nombre_visible) util.gin_trgm_ops);

--
-- Name: articulo_medio_idx; Type: INDEX; Schema: temas; Owner: -
--

CREATE INDEX articulo_medio_idx ON temas.articulo USING btree (medio_id);

--
-- Name: articulo_publicado_idx; Type: INDEX; Schema: temas; Owner: -
--

CREATE INDEX articulo_publicado_idx ON temas.articulo USING btree (publicado_en);

--
-- Name: declaracion_reportada_figura_idx; Type: INDEX; Schema: temas; Owner: -
--

CREATE INDEX declaracion_reportada_figura_idx ON temas.declaracion_reportada USING btree (figura_id);

--
-- Name: evento_salida_tipo_idx; Type: INDEX; Schema: temas; Owner: -
--

CREATE INDEX evento_salida_tipo_idx ON temas.evento_salida USING btree (tipo_evento, id);

--
-- Name: tema_articulo_articulo_idx; Type: INDEX; Schema: temas; Owner: -
--

CREATE INDEX tema_articulo_articulo_idx ON temas.tema_articulo USING btree (articulo_id);

--
-- Name: tema_ventana_idx; Type: INDEX; Schema: temas; Owner: -
--

CREATE INDEX tema_ventana_idx ON temas.tema USING btree (ventana_fin DESC, posicion);

--
-- Name: afirmacion_declaracion_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX afirmacion_declaracion_idx ON verificacion.afirmacion USING btree (declaracion_id) WHERE (declaracion_id IS NOT NULL);

--
-- Name: afirmacion_fragmento_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX afirmacion_fragmento_idx ON verificacion.afirmacion USING btree (fragmento_enlace_id) WHERE (fragmento_enlace_id IS NOT NULL);

--
-- Name: afirmacion_publicacion_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX afirmacion_publicacion_idx ON verificacion.afirmacion USING btree (publicacion_id) WHERE (publicacion_id IS NOT NULL);

--
-- Name: afirmacion_reportada_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX afirmacion_reportada_idx ON verificacion.afirmacion USING btree (declaracion_reportada_id) WHERE (declaracion_reportada_id IS NOT NULL);

--
-- Name: enlace_reuso_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX enlace_reuso_idx ON verificacion.enlace USING btree (huella, url);

--
-- Name: enlace_solicitante_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX enlace_solicitante_idx ON verificacion.enlace USING btree (solicitado_por, creado_en);

--
-- Name: evento_salida_tipo_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX evento_salida_tipo_idx ON verificacion.evento_salida USING btree (tipo_evento, id);

--
-- Name: resultado_prueba_codigo_prueba_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX resultado_prueba_codigo_prueba_idx ON verificacion.resultado_prueba USING btree (codigo_prueba);

--
-- Name: revision_humana_verificacion_id_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX revision_humana_verificacion_id_idx ON verificacion.revision_humana USING btree (verificacion_id);

--
-- Name: verificacion_motivo_sin_dato_idx; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE INDEX verificacion_motivo_sin_dato_idx ON verificacion.verificacion USING btree (motivo_sin_dato);

--
-- Name: intento intento_credencial_alias_fkey; Type: FK CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.intento
    ADD CONSTRAINT intento_credencial_alias_fkey FOREIGN KEY (credencial_alias) REFERENCES ia.credencial(alias);

--
-- Name: intento intento_trabajo_id_fkey; Type: FK CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.intento
    ADD CONSTRAINT intento_trabajo_id_fkey FOREIGN KEY (trabajo_id) REFERENCES ia.trabajo(id);

--
-- Name: alerta alerta_observacion_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.alerta
    ADD CONSTRAINT alerta_observacion_id_fkey FOREIGN KEY (observacion_id) REFERENCES oficial.observacion(id);

--
-- Name: alerta alerta_serie_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.alerta
    ADD CONSTRAINT alerta_serie_id_fkey FOREIGN KEY (serie_id) REFERENCES oficial.serie(id);

--
-- Name: aprobacion_serie aprobacion_serie_serie_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.aprobacion_serie
    ADD CONSTRAINT aprobacion_serie_serie_id_fkey FOREIGN KEY (serie_id) REFERENCES oficial.serie(id);

--
-- Name: archivo_original archivo_original_descarga_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.archivo_original
    ADD CONSTRAINT archivo_original_descarga_id_fkey FOREIGN KEY (descarga_id) REFERENCES oficial.descarga(id);

--
-- Name: comparacion_contraste comparacion_contraste_observacion_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.comparacion_contraste
    ADD CONSTRAINT comparacion_contraste_observacion_id_fkey FOREIGN KEY (observacion_id) REFERENCES oficial.observacion(id);

--
-- Name: descarga descarga_serie_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.descarga
    ADD CONSTRAINT descarga_serie_id_fkey FOREIGN KEY (serie_id) REFERENCES oficial.serie(id);

--
-- Name: diferencia_version diferencia_version_serie_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.diferencia_version
    ADD CONSTRAINT diferencia_version_serie_id_fkey FOREIGN KEY (serie_id) REFERENCES oficial.serie(id) ON DELETE CASCADE;

--
-- Name: evento_alerta evento_alerta_alerta_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.evento_alerta
    ADD CONSTRAINT evento_alerta_alerta_id_fkey FOREIGN KEY (alerta_id) REFERENCES oficial.alerta(id);

--
-- Name: nota_serie nota_serie_serie_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.nota_serie
    ADD CONSTRAINT nota_serie_serie_id_fkey FOREIGN KEY (serie_id) REFERENCES oficial.serie(id) ON DELETE CASCADE;

--
-- Name: observacion observacion_descarga_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.observacion
    ADD CONSTRAINT observacion_descarga_id_fkey FOREIGN KEY (descarga_id) REFERENCES oficial.descarga(id);

--
-- Name: observacion observacion_serie_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.observacion
    ADD CONSTRAINT observacion_serie_id_fkey FOREIGN KEY (serie_id) REFERENCES oficial.serie(id);

--
-- Name: serie serie_fuente_canal_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.serie
    ADD CONSTRAINT serie_fuente_canal_id_fkey FOREIGN KEY (fuente_canal_id) REFERENCES oficial.fuente(id);

--
-- Name: serie serie_fuente_productora_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.serie
    ADD CONSTRAINT serie_fuente_productora_id_fkey FOREIGN KEY (fuente_productora_id) REFERENCES oficial.fuente(id);

--
-- Name: serie serie_indicador_id_fkey; Type: FK CONSTRAINT; Schema: oficial; Owner: -
--

ALTER TABLE ONLY oficial.serie
    ADD CONSTRAINT serie_indicador_id_fkey FOREIGN KEY (indicador_id) REFERENCES oficial.indicador(id);

--
-- Name: bitacora_comunidad bitacora_comunidad_comunidad_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.bitacora_comunidad
    ADD CONSTRAINT bitacora_comunidad_comunidad_id_fkey FOREIGN KEY (comunidad_id) REFERENCES social.comunidad(id);

--
-- Name: bitacora_figura bitacora_figura_actor_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.bitacora_figura
    ADD CONSTRAINT bitacora_figura_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES social.usuario(id);

--
-- Name: bitacora_figura bitacora_figura_figura_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.bitacora_figura
    ADD CONSTRAINT bitacora_figura_figura_id_fkey FOREIGN KEY (figura_id) REFERENCES social.figura_publica(id);

--
-- Name: cambio_rol cambio_rol_actor_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.cambio_rol
    ADD CONSTRAINT cambio_rol_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES social.usuario(id);

--
-- Name: cambio_rol cambio_rol_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.cambio_rol
    ADD CONSTRAINT cambio_rol_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: comunidad comunidad_creada_por_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.comunidad
    ADD CONSTRAINT comunidad_creada_por_fkey FOREIGN KEY (creada_por) REFERENCES social.usuario(id);

--
-- Name: declaracion_etiqueta declaracion_etiqueta_declaracion_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.declaracion_etiqueta
    ADD CONSTRAINT declaracion_etiqueta_declaracion_id_fkey FOREIGN KEY (declaracion_id) REFERENCES social.declaracion(id);

--
-- Name: declaracion_etiqueta declaracion_etiqueta_etiqueta_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.declaracion_etiqueta
    ADD CONSTRAINT declaracion_etiqueta_etiqueta_id_fkey FOREIGN KEY (etiqueta_id) REFERENCES social.etiqueta(id);

--
-- Name: declaracion declaracion_figura_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.declaracion
    ADD CONSTRAINT declaracion_figura_id_fkey FOREIGN KEY (figura_id) REFERENCES social.figura_publica(id);

--
-- Name: declaracion declaracion_registrada_por_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.declaracion
    ADD CONSTRAINT declaracion_registrada_por_fkey FOREIGN KEY (registrada_por) REFERENCES social.usuario(id);

--
-- Name: entrega_evento entrega_evento_evento_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.entrega_evento
    ADD CONSTRAINT entrega_evento_evento_id_fkey FOREIGN KEY (evento_id) REFERENCES social.evento_salida(id);

--
-- Name: figura_publica figura_publica_creada_por_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.figura_publica
    ADD CONSTRAINT figura_publica_creada_por_fkey FOREIGN KEY (creada_por) REFERENCES social.usuario(id);

--
-- Name: integrante integrante_comunidad_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.integrante
    ADD CONSTRAINT integrante_comunidad_id_fkey FOREIGN KEY (comunidad_id) REFERENCES social.comunidad(id);

--
-- Name: integrante integrante_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.integrante
    ADD CONSTRAINT integrante_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: mencion_figura mencion_figura_figura_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.mencion_figura
    ADD CONSTRAINT mencion_figura_figura_id_fkey FOREIGN KEY (figura_id) REFERENCES social.figura_publica(id);

--
-- Name: mencion_figura mencion_figura_publicacion_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.mencion_figura
    ADD CONSTRAINT mencion_figura_publicacion_id_fkey FOREIGN KEY (publicacion_id) REFERENCES social.publicacion(id);

--
-- Name: mencion_usuario mencion_usuario_publicacion_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.mencion_usuario
    ADD CONSTRAINT mencion_usuario_publicacion_id_fkey FOREIGN KEY (publicacion_id) REFERENCES social.publicacion(id);

--
-- Name: mencion_usuario mencion_usuario_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.mencion_usuario
    ADD CONSTRAINT mencion_usuario_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: nombre_anterior nombre_anterior_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.nombre_anterior
    ADD CONSTRAINT nombre_anterior_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: propuesta_figura propuesta_figura_figura_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.propuesta_figura
    ADD CONSTRAINT propuesta_figura_figura_id_fkey FOREIGN KEY (figura_id) REFERENCES social.figura_publica(id);

--
-- Name: propuesta_figura propuesta_figura_propuesta_por_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.propuesta_figura
    ADD CONSTRAINT propuesta_figura_propuesta_por_fkey FOREIGN KEY (propuesta_por) REFERENCES social.usuario(id);

--
-- Name: propuesta_figura propuesta_figura_resuelta_por_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.propuesta_figura
    ADD CONSTRAINT propuesta_figura_resuelta_por_fkey FOREIGN KEY (resuelta_por) REFERENCES social.usuario(id);

--
-- Name: publicacion publicacion_autor_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion
    ADD CONSTRAINT publicacion_autor_id_fkey FOREIGN KEY (autor_id) REFERENCES social.usuario(id);

--
-- Name: publicacion publicacion_comparte_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion
    ADD CONSTRAINT publicacion_comparte_id_fkey FOREIGN KEY (comparte_id) REFERENCES social.publicacion(id);

--
-- Name: publicacion publicacion_comunidad_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion
    ADD CONSTRAINT publicacion_comunidad_id_fkey FOREIGN KEY (comunidad_id) REFERENCES social.comunidad(id);

--
-- Name: publicacion_etiqueta publicacion_etiqueta_etiqueta_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion_etiqueta
    ADD CONSTRAINT publicacion_etiqueta_etiqueta_id_fkey FOREIGN KEY (etiqueta_id) REFERENCES social.etiqueta(id);

--
-- Name: publicacion_etiqueta publicacion_etiqueta_publicacion_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion_etiqueta
    ADD CONSTRAINT publicacion_etiqueta_publicacion_id_fkey FOREIGN KEY (publicacion_id) REFERENCES social.publicacion(id);

--
-- Name: publicacion publicacion_responde_a_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.publicacion
    ADD CONSTRAINT publicacion_responde_a_id_fkey FOREIGN KEY (responde_a_id) REFERENCES social.publicacion(id);

--
-- Name: reaccion reaccion_publicacion_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.reaccion
    ADD CONSTRAINT reaccion_publicacion_id_fkey FOREIGN KEY (publicacion_id) REFERENCES social.publicacion(id);

--
-- Name: reaccion reaccion_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.reaccion
    ADD CONSTRAINT reaccion_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: seguimiento seguimiento_seguido_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.seguimiento
    ADD CONSTRAINT seguimiento_seguido_id_fkey FOREIGN KEY (seguido_id) REFERENCES social.usuario(id);

--
-- Name: seguimiento seguimiento_seguidor_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.seguimiento
    ADD CONSTRAINT seguimiento_seguidor_id_fkey FOREIGN KEY (seguidor_id) REFERENCES social.usuario(id);

--
-- Name: sesion sesion_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.sesion
    ADD CONSTRAINT sesion_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: solicitud_ingreso solicitud_ingreso_comunidad_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.solicitud_ingreso
    ADD CONSTRAINT solicitud_ingreso_comunidad_id_fkey FOREIGN KEY (comunidad_id) REFERENCES social.comunidad(id);

--
-- Name: solicitud_ingreso solicitud_ingreso_resuelta_por_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.solicitud_ingreso
    ADD CONSTRAINT solicitud_ingreso_resuelta_por_fkey FOREIGN KEY (resuelta_por) REFERENCES social.usuario(id);

--
-- Name: solicitud_ingreso solicitud_ingreso_usuario_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.solicitud_ingreso
    ADD CONSTRAINT solicitud_ingreso_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES social.usuario(id);

--
-- Name: tendencia tendencia_etiqueta_id_fkey; Type: FK CONSTRAINT; Schema: social; Owner: -
--

ALTER TABLE ONLY social.tendencia
    ADD CONSTRAINT tendencia_etiqueta_id_fkey FOREIGN KEY (etiqueta_id) REFERENCES social.etiqueta(id);

--
-- Name: articulo articulo_medio_id_fkey; Type: FK CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.articulo
    ADD CONSTRAINT articulo_medio_id_fkey FOREIGN KEY (medio_id) REFERENCES temas.medio(id);

--
-- Name: declaracion_reportada declaracion_reportada_articulo_id_fkey; Type: FK CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.declaracion_reportada
    ADD CONSTRAINT declaracion_reportada_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES temas.articulo(id);

--
-- Name: entrega_evento entrega_evento_evento_id_fkey; Type: FK CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.entrega_evento
    ADD CONSTRAINT entrega_evento_evento_id_fkey FOREIGN KEY (evento_id) REFERENCES temas.evento_salida(id);

--
-- Name: imagen_tema imagen_tema_tema_id_fkey; Type: FK CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.imagen_tema
    ADD CONSTRAINT imagen_tema_tema_id_fkey FOREIGN KEY (tema_id) REFERENCES temas.tema(id);

--
-- Name: tema_articulo tema_articulo_articulo_id_fkey; Type: FK CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.tema_articulo
    ADD CONSTRAINT tema_articulo_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES temas.articulo(id);

--
-- Name: tema_articulo tema_articulo_tema_id_fkey; Type: FK CONSTRAINT; Schema: temas; Owner: -
--

ALTER TABLE ONLY temas.tema_articulo
    ADD CONSTRAINT tema_articulo_tema_id_fkey FOREIGN KEY (tema_id) REFERENCES temas.tema(id);

--
-- Name: afirmacion afirmacion_fragmento_enlace_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.afirmacion
    ADD CONSTRAINT afirmacion_fragmento_enlace_id_fkey FOREIGN KEY (fragmento_enlace_id) REFERENCES verificacion.fragmento_enlace(id);

--
-- Name: consulta_externa consulta_externa_afirmacion_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.consulta_externa
    ADD CONSTRAINT consulta_externa_afirmacion_id_fkey FOREIGN KEY (afirmacion_id) REFERENCES verificacion.afirmacion(id);

--
-- Name: entrega_evento entrega_evento_evento_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.entrega_evento
    ADD CONSTRAINT entrega_evento_evento_id_fkey FOREIGN KEY (evento_id) REFERENCES verificacion.evento_salida(id);

--
-- Name: evidencia evidencia_verificacion_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.evidencia
    ADD CONSTRAINT evidencia_verificacion_id_fkey FOREIGN KEY (verificacion_id) REFERENCES verificacion.verificacion(id);

--
-- Name: fragmento_enlace fragmento_enlace_enlace_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.fragmento_enlace
    ADD CONSTRAINT fragmento_enlace_enlace_id_fkey FOREIGN KEY (enlace_id) REFERENCES verificacion.enlace(id);

--
-- Name: guia_redactada guia_redactada_afirmacion_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.guia_redactada
    ADD CONSTRAINT guia_redactada_afirmacion_id_fkey FOREIGN KEY (afirmacion_id) REFERENCES verificacion.afirmacion(id);

--
-- Name: resultado_prueba resultado_prueba_codigo_prueba_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.resultado_prueba
    ADD CONSTRAINT resultado_prueba_codigo_prueba_fkey FOREIGN KEY (codigo_prueba) REFERENCES verificacion.prueba_robustez(codigo);

--
-- Name: resultado_prueba resultado_prueba_verificacion_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.resultado_prueba
    ADD CONSTRAINT resultado_prueba_verificacion_id_fkey FOREIGN KEY (verificacion_id) REFERENCES verificacion.verificacion(id);

--
-- Name: revision_humana revision_humana_verificacion_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.revision_humana
    ADD CONSTRAINT revision_humana_verificacion_id_fkey FOREIGN KEY (verificacion_id) REFERENCES verificacion.verificacion(id);

--
-- Name: verificacion verificacion_afirmacion_id_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.verificacion
    ADD CONSTRAINT verificacion_afirmacion_id_fkey FOREIGN KEY (afirmacion_id) REFERENCES verificacion.afirmacion(id);

--
-- Name: verificacion_externa verificacion_externa_consulta_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.verificacion_externa
    ADD CONSTRAINT verificacion_externa_consulta_fkey FOREIGN KEY (afirmacion_id) REFERENCES verificacion.consulta_externa(afirmacion_id);

--
-- Name: verificacion verificacion_motivo_sin_dato_fkey; Type: FK CONSTRAINT; Schema: verificacion; Owner: -
--

ALTER TABLE ONLY verificacion.verificacion
    ADD CONSTRAINT verificacion_motivo_sin_dato_fkey FOREIGN KEY (motivo_sin_dato) REFERENCES verificacion.motivo_sin_dato(codigo);
