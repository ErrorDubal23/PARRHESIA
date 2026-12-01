-- 04_views.sql · Vistas y la vista materializada
-- Exportado de la base con pg_dump por scripts/entrega/generar_entrega.py (2026-11-30).
-- Solo para leer: la base se crea con las migraciones de db/migrations/ (el contenedor 'preparar'
-- las aplica en orden). Este archivo agrupa por tipo lo que las migraciones construyen.

--
-- Name: ultimo_dato_serie; Type: VIEW; Schema: oficial; Owner: -
--

CREATE VIEW oficial.ultimo_dato_serie AS
 WITH vigentes AS (
         SELECT DISTINCT ON (o.serie_id, o.periodo, o.territorio) o.serie_id,
            o.periodo,
            o.estado
           FROM oficial.observacion o
          ORDER BY o.serie_id, o.periodo, o.territorio, o.secuencia DESC
        )
 SELECT s.id AS serie_id,
    s.codigo AS codigo_serie,
    i.codigo AS codigo_indicador,
    max(v.periodo) AS ultimo_periodo,
    count(DISTINCT v.periodo) AS total_periodos
   FROM ((oficial.serie s
     JOIN oficial.indicador i ON ((i.id = s.indicador_id)))
     LEFT JOIN vigentes v ON (((v.serie_id = s.id) AND (v.estado = 'aceptada'::text))))
  WHERE s.aprobada
  GROUP BY s.id, s.codigo, i.codigo;

--
-- Name: VIEW ultimo_dato_serie; Type: COMMENT; Schema: oficial; Owner: -
--

COMMENT ON VIEW oficial.ultimo_dato_serie IS 'Cada serie aprobada con su último periodo vigente y aceptado, y cuántos periodos tiene';

--
-- Name: actividad_comunidad; Type: VIEW; Schema: social; Owner: -
--

CREATE VIEW social.actividad_comunidad AS
 SELECT c.id AS comunidad_id,
    c.nombre,
    c.privacidad,
    c.total_integrantes,
    count(p.id) AS total_publicaciones,
    max(p.creado_en) AS ultima_publicacion
   FROM (social.comunidad c
     LEFT JOIN social.publicacion p ON (((p.comunidad_id = c.id) AND (p.estado = 'visible'::text))))
  GROUP BY c.id, c.nombre, c.privacidad, c.total_integrantes;

--
-- Name: VIEW actividad_comunidad; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON VIEW social.actividad_comunidad IS 'Integrantes, publicaciones visibles y fecha de la última publicación de cada comunidad';

--
-- Name: equipo; Type: VIEW; Schema: social; Owner: -
--

CREATE VIEW social.equipo AS
 SELECT id,
    nombre_usuario,
    nombre_visible,
    rol,
    ( SELECT max(c.creado_en) AS max
           FROM social.cambio_rol c
          WHERE (c.usuario_id = u.id)) AS desde
   FROM social.usuario u
  WHERE ((rol = ANY (ARRAY['verificador'::text, 'admin'::text])) AND (estado = 'activo'::text));

--
-- Name: VIEW equipo; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON VIEW social.equipo IS 'Cuentas activas con rol de verificador o administrador';

--
-- Name: perfil_publico; Type: VIEW; Schema: social; Owner: -
--

CREATE VIEW social.perfil_publico AS
 SELECT id,
    nombre_usuario,
    nombre_visible,
    biografia,
    rol,
    estado,
    foto,
    creado_en,
    ( SELECT count(*) AS count
           FROM social.seguimiento s
          WHERE (s.seguido_id = u.id)) AS seguidores,
    ( SELECT count(*) AS count
           FROM social.seguimiento s
          WHERE (s.seguidor_id = u.id)) AS seguidos,
    ( SELECT count(*) AS count
           FROM social.publicacion p
          WHERE ((p.autor_id = u.id) AND (p.estado = 'visible'::text))) AS publicaciones
   FROM social.usuario u;

--
-- Name: VIEW perfil_publico; Type: COMMENT; Schema: social; Owner: -
--

COMMENT ON VIEW social.perfil_publico IS 'Datos públicos de cada cuenta con seguidores, seguidos y publicaciones visibles (sin correo ni clave)';

--
-- Name: cobertura_por_medio; Type: VIEW; Schema: temas; Owner: -
--

CREATE VIEW temas.cobertura_por_medio AS
 WITH ventana AS (
         SELECT tema.ventana_inicio,
            tema.ventana_fin
           FROM temas.tema
          ORDER BY tema.ventana_fin DESC, tema.ventana_inicio DESC
         LIMIT 1
        )
 SELECT m.id AS medio_id,
    m.nombre,
    m.habilitado,
    count(DISTINCT a.id) AS articulos_totales,
    count(DISTINCT a.id) FILTER (WHERE ((a.publicado_en >= w.ventana_inicio) AND (a.publicado_en <= w.ventana_fin))) AS articulos_ventana,
    count(DISTINCT ta.tema_id) AS temas_ventana,
    max(a.publicado_en) AS ultimo_articulo
   FROM (((temas.medio m
     LEFT JOIN ventana w ON (true))
     LEFT JOIN temas.articulo a ON ((a.medio_id = m.id)))
     LEFT JOIN temas.tema_articulo ta ON (((ta.articulo_id = a.id) AND (ta.tema_id IN ( SELECT t.id
           FROM temas.tema t
          WHERE ((t.ventana_inicio = w.ventana_inicio) AND (t.ventana_fin = w.ventana_fin)))))))
  GROUP BY m.id, m.nombre, m.habilitado;

--
-- Name: VIEW cobertura_por_medio; Type: COMMENT; Schema: temas; Owner: -
--

COMMENT ON VIEW temas.cobertura_por_medio IS 'Artículos de cada medio (en total y en la ventana actual), en cuántos temas actuales aparece y su último artículo';

--
-- Name: conclusiones_por_indicador; Type: MATERIALIZED VIEW; Schema: verificacion; Owner: -
--

CREATE MATERIALIZED VIEW verificacion.conclusiones_por_indicador AS
 WITH vigentes AS (
         SELECT DISTINCT ON (v_1.afirmacion_id) v_1.afirmacion_id,
            v_1.conclusion
           FROM verificacion.verificacion v_1
          ORDER BY v_1.afirmacion_id, v_1.version DESC
        )
 SELECT a.codigo_indicador,
    v.conclusion,
    count(*) AS total
   FROM (vigentes v
     JOIN verificacion.afirmacion a ON ((a.id = v.afirmacion_id)))
  GROUP BY a.codigo_indicador, v.conclusion
  WITH NO DATA;

--
-- Name: MATERIALIZED VIEW conclusiones_por_indicador; Type: COMMENT; Schema: verificacion; Owner: -
--

COMMENT ON MATERIALIZED VIEW verificacion.conclusiones_por_indicador IS 'Cuántas cifras verificadas (versión vigente) quedaron en cada conclusión, por indicador. Se refresca tras cada verificación';

--
-- Name: conclusiones_por_indicador_uq; Type: INDEX; Schema: verificacion; Owner: -
--

CREATE UNIQUE INDEX conclusiones_por_indicador_uq ON verificacion.conclusiones_por_indicador USING btree (codigo_indicador, conclusion);
