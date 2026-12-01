-- 06_seed.sql · Datos de prueba mínimos, en SQL puro
--
-- Crea tres cuentas, una comunidad, seguimientos, publicaciones, una respuesta, una compartida y reacciones.
-- Todo entra por los procedimientos almacenados (registrar_usuario, publicar, seguir, reaccionar,
-- crear_comunidad…), así que pasa por las mismas validaciones, triggers, contadores y outbox que la app: el
-- servicio de grafo lo copia solo a Neo4j.
--
-- Se puede correr varias veces: si las cuentas ya existen, no hace nada.
--
--   docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < sql/06_seed.sql
--
-- Contraseña de las tres cuentas: semilla2026 (correos semilla_ana@demo.parrhesia.local, etc.).
-- La demostración completa (44 personas, figuras públicas, declaraciones y comunidades) la carga
-- db/semillas/demo.py, que usa los mismos procedimientos. Los datos oficiales los cargan los conectores (src/app).

DO $$
DECLARE
    clave constant text := '$argon2id$v=19$m=65536,t=3,p=4$KWq1JxzQhPsqVCYQrVhN9Q$h5Npch4awtabPe3D7qWusOCuwAfDce8ivJDeePyiRko';
    ana uuid; beto uuid; carla uuid;
    comunidad uuid; p1 uuid; p2 uuid; p3 uuid; respuesta uuid; compartida uuid;
    resultado text;
BEGIN
    IF EXISTS (SELECT 1 FROM social.usuario WHERE nombre_usuario = 'semilla_ana') THEN
        RAISE NOTICE 'Las cuentas de la semilla ya existen: no se hace nada.';
        RETURN;
    END IF;

    -- Cuentas
    CALL social.registrar_usuario('semilla_ana', 'Ana Semilla', 'semilla_ana@demo.parrhesia.local', clave, ana);
    CALL social.registrar_usuario('semilla_beto', 'Beto Semilla', 'semilla_beto@demo.parrhesia.local', clave, beto);
    CALL social.registrar_usuario('semilla_carla', 'Carla Semilla', 'semilla_carla@demo.parrhesia.local', clave, carla);
    CALL social.actualizar_perfil(ana, 'Ana Semilla', 'semilla_ana', 'Cuenta creada por sql/06_seed.sql.');

    -- Red: Beto y Carla siguen a Ana; Ana sigue a Beto
    CALL social.seguir(beto, ana);
    CALL social.seguir(carla, ana);
    CALL social.seguir(ana, beto);

    -- Publicaciones (opiniones sin cifras: no pasan por la verificación)
    CALL social.publicar(ana, 'Me gustaría que las cifras públicas se discutieran con la fuente al lado. #DatosAbiertos', NULL, NULL, NULL, p1);
    CALL social.publicar(beto, 'El transporte público de la ciudad necesita más rutas nocturnas. #Movilidad', NULL, NULL, NULL, p2);
    CALL social.publicar(beto, 'De acuerdo, @semilla_ana: con la fuente se discute mejor.', p1, NULL, NULL, respuesta);
    CALL social.publicar(carla, NULL, NULL, p2, NULL, compartida);

    -- Reacciones
    CALL social.reaccionar(p1, beto, 'util');
    CALL social.reaccionar(p1, carla, 'me_gusta');
    CALL social.reaccionar(p2, ana, 'me_gusta');

    -- Comunidad pública: Ana la crea (queda de administradora) y Carla entra
    CALL social.crear_comunidad(ana, 'Semilla de datos abiertos', 'Comunidad de prueba creada por sql/06_seed.sql.', NULL, 'publica', comunidad);
    CALL social.entrar_a_comunidad(carla, comunidad, NULL, resultado);
    CALL social.publicar_en_comunidad(carla, comunidad, 'Primera publicación de la comunidad de prueba. #DatosAbiertos', NULL, p3);

    RAISE NOTICE 'Semilla cargada: 3 cuentas, 5 publicaciones, 3 seguimientos, 3 reacciones y 1 comunidad.';
END
$$;

-- Lo que dejó la semilla, leído con las vistas
SELECT nombre_usuario, seguidores, seguidos, publicaciones
FROM social.perfil_publico WHERE nombre_usuario LIKE 'semilla\_%' ORDER BY nombre_usuario;
SELECT nombre, total_integrantes, total_publicaciones FROM social.actividad_comunidad
WHERE nombre = 'Semilla de datos abiertos';
