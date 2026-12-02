# Diccionario de datos

Generado por `scripts/entrega/generar_entrega.py` desde la base; no se edita a mano.


68 tablas y 473 columnas en 5 esquemas.


## Esquema `oficial`


### `oficial.alerta`

Marca que pide revisión humana. Solo cambia de estado, y siempre con su evento

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `serie_id` | uuid | no | FK → oficial.serie | Serie con el problema (llave foránea) |
| `observacion_id` | uuid | no | FK → oficial.observacion | Observación que lo produjo (llave foránea) |
| `periodo` | text | no |  | Periodo afectado (AAAA, AAAA-MM o AAAA-MM-DD) |
| `territorio` | text | no |  | Territorio afectado (national o código del departamento) |
| `tipo` | text | no |  | Problema detectado (valor_faltante, fuera_de_rango, salto, contraste_no_coincide…) |
| `valor` | numeric | sí |  | Valor que causó la alerta |
| `estado` | text | no |  | abierta o cerrada |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `oficial.aprobacion_serie`

Cada estado de aprobación visto en git, aunque la ficha cambie después. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `serie_id` | uuid | no | FK → oficial.serie, UQ | Serie aprobada (llave foránea) |
| `estado` | text | no | UQ | pendiente, aprobada o rechazada |
| `huella_contenido` | text | sí | UQ | Huella de la ficha que se aprobó: si la ficha cambia, la aprobación no vale |
| `aprobada_por` | text | sí | UQ | Quién la aprobó |
| `aprobada_el` | date | sí | UQ | Fecha de la aprobación |
| `comentarios` | text | sí |  | Comentarios de quien revisó |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.archivo_evidencia`

Líneas de los manifiestos de evidencia (publicaciones oficiales descargadas). Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `manifiesto` | text | no | UQ | Manifiesto de evidencia del que sale la línea |
| `fuente` | text | no | UQ | Fuente oficial que publicó el archivo |
| `url` | text | no |  | Dirección de donde se descargó |
| `descargado_en` | timestamp with time zone | no | UQ | Cuándo se descargó |
| `sha256` | text | no | UQ | Huella SHA-256 del archivo |
| `tamano` | bigint | no |  | Tamaño en bytes |
| `ubicacion` | text | no |  | Ruta del archivo guardado |
| `cambio` | boolean | no |  | Si cambió frente a la descarga anterior del mismo archivo |
| `ultima_modificacion` | text | sí |  | Fecha de modificación que declara el servidor de la fuente |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.archivo_original`

Los archivos originales de una descarga, con su huella. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `descarga_id` | uuid | no | FK → oficial.descarga | Descarga a la que pertenece (llave foránea) |
| `nombre` | text | no |  | Nombre del archivo |
| `url` | text | no |  | Dirección de donde se descargó |
| `sha256` | text | no |  | Huella SHA-256 del archivo |
| `ubicacion` | text | no |  | Ruta del archivo guardado |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.brecha_contexto`

Catálogo de brechas de contexto que detectan las pruebas de robustez

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `codigo` | text | no | UQ | Código único de la brecha |
| `nombre` | text | no |  | Nombre corto para mostrar |
| `explicacion` | text | no |  | Qué contexto le falta a la cifra cuando aparece la brecha |
| `prueba` | text | sí |  | Prueba de robustez que la detecta |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `oficial.comparacion_contraste`

Cada comparación contra una segunda fuente detrás del estado de contraste. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `observacion_id` | uuid | no | FK → oficial.observacion | Observación comparada (llave foránea) |
| `fuente` | text | no |  | Segunda fuente usada para contrastar |
| `nivel` | text | no |  | mensual o anual |
| `periodo_comparado` | text | no |  | Periodo que se comparó |
| `valor_fuente` | numeric | sí |  | Valor que publica la segunda fuente |
| `valor_serie` | numeric | sí |  | Valor de nuestra serie |
| `tolerancia` | numeric | no |  | Diferencia máxima aceptada |
| `resultado` | text | no |  | paso, pendiente o fallo |
| `diferencia_conocida` | boolean | no |  | Si es una diferencia ya documentada entre fuentes |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.consulta_fuente`

Páginas oficiales donde una persona puede comprobar cada indicador por su cuenta

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `codigo_indicador` | text | no | UQ | Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping) |
| `orden` | smallint | no | UQ | Orden en que se muestra |
| `nombre` | text | no |  | Nombre de la página oficial |
| `url` | text | no |  | Dirección de la página oficial |
| `como_leer` | text | no |  | Cómo encontrar el dato en esa página |

### `oficial.descarga`

Una descarga de una serie desde su canal. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `serie_id` | uuid | no | FK → oficial.serie | Serie descargada (llave foránea) |
| `canal` | text | no |  | Canal por el que se descargó (SUAMECA, datos.gov.co, web del DANE…) |
| `descargado_en` | timestamp with time zone | no |  | Cuándo se descargó |
| `actualizado_fuente` | text | sí |  | Fecha de actualización que declara la fuente |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.diferencia_version`

Diferencias conocidas entre fuentes, con el valor exacto de cada una. Copia de git

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `serie_id` | uuid | no | FK → oficial.serie, UQ | Serie (llave foránea) |
| `periodo` | text | no | UQ | Periodo con la diferencia |
| `nivel` | text | no | UQ | mensual o anual |
| `fuente` | text | no | UQ | Fuente que publica el otro valor |
| `valor_fuente` | numeric | no |  | Valor de esa fuente |
| `valor_serie` | numeric | no |  | Valor de nuestra serie |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `oficial.evento_alerta`

Historial de cada alerta: quién, cuándo y por qué. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `alerta_id` | uuid | no | FK → oficial.alerta | Alerta (llave foránea) |
| `evento` | text | no |  | abierta, comentada, cerrada o reabierta |
| `actor` | text | no |  | Quién hizo el cambio |
| `motivo` | text | sí |  | Por qué |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.fuente`

Productores (DANE, Policía…) y canales de acceso (SUAMECA, datos.gov.co). Copia de git

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `codigo` | text | no | UQ | Código único (dane, policia, banrep…) |
| `nombre` | text | no |  | Nombre oficial |
| `rol` | text | no |  | productor (quien mide) o canal_acceso (por donde se descarga) |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `oficial.indicador`

Los 8 indicadores de la v1. Copia de git

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `codigo` | text | no | UQ | Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping) |
| `categoria` | text | no |  | economia o seguridad |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `oficial.nota_serie`

Notas de una serie (cambios de metodología, conflictos entre fuentes). Copia de git

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `serie_id` | uuid | no | FK → oficial.serie, UQ | Serie (llave foránea) |
| `clave_nota` | text | no | UQ | Clave estable de la nota en el catálogo |
| `tipo` | text | no |  | Clase de nota (cambio de metodología, conflicto entre fuentes…) |
| `vigente_desde` | text | sí |  | Desde qué periodo aplica |
| `vigente_hasta` | text | sí |  | Hasta qué periodo aplica (vacío si sigue vigente) |
| `estado` | text | no |  | Si la nota está vigente o fue reemplazada |
| `contenido` | jsonb | no |  | Texto de la nota |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `oficial.observacion`

Un valor oficial de un periodo; una versión nueva es una fila nueva. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `secuencia` | bigint | no | UQ | Orden de llegada: para un mismo periodo y territorio manda la secuencia mayor |
| `serie_id` | uuid | no | FK → oficial.serie | Serie (llave foránea) |
| `descarga_id` | uuid | no | FK → oficial.descarga | Descarga de donde salió el valor (llave foránea) |
| `periodo` | text | no |  | Periodo (AAAA, AAAA-MM o AAAA-MM-DD) |
| `territorio` | text | no |  | national o código del departamento |
| `valor` | numeric | sí |  | Valor oficial, tal como lo publica la fuente |
| `estado` | text | no |  | en_cuarentena o aceptada: solo lo aceptado se usa para verificar |
| `estado_contraste` | text | no |  | Resultado del contraste con una segunda fuente (paso, pendiente, no_aplica, no_disponible, fallo) |
| `nivel_contraste` | text | sí |  | mensual o anual |
| `marcas` | text[] | no |  | Problemas detectados por las pruebas de calidad (los siete filtros) |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `oficial.serie`

Una ficha del catálogo: qué se mide, cómo y de dónde. Copia de git

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `codigo` | text | no | UQ | Código único de la serie |
| `indicador_id` | uuid | no | FK → oficial.indicador | Indicador que mide (llave foránea) |
| `fuente_productora_id` | uuid | no | FK → oficial.fuente | Quién produce el dato (llave foránea) |
| `fuente_canal_id` | uuid | no | FK → oficial.fuente | Por dónde se descarga (llave foránea) |
| `variante` | text | no |  | Variante (anual, mensual, anio_corrido, tasa, conteo, nominal, real) |
| `nombre` | text | no |  | Nombre para mostrar |
| `unidad` | text | no |  | Unidad de medida |
| `etiqueta_unidad` | text | no |  | Unidad como se muestra (%, personas, COP…) |
| `frecuencia` | text | no |  | mensual o anual |
| `geografia` | text | no |  | national o departamental |
| `huella_contenido` | text | no |  | Huella de la ficha del catálogo |
| `aprobada` | boolean | no |  | Si la ficha está aprobada: solo las aprobadas se publican |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

## Esquema `social`


### `social.bitacora_comunidad`

Registro de las acciones de administración y moderación. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `comunidad_id` | uuid | no | FK → social.comunidad | Comunidad (llave foránea) |
| `actor_id` | uuid | no |  | Quién hizo la acción (llave foránea) |
| `accion` | text | no |  | Qué hizo (creada, ingreso, expulsion, papel_asignado…) |
| `afectado_id` | uuid | sí |  | A quién afectó (llave foránea) |
| `publicacion_id` | uuid | sí |  | Publicación afectada, si aplica (llave foránea) |
| `motivo` | text | sí |  | Por qué |
| `datos` | jsonb | no |  | Detalle en JSON |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.bitacora_figura`

Cambios de cada ficha de figura pública (antes y después). Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `figura_id` | uuid | no | FK → social.figura_publica | Figura pública (llave foránea) |
| `actor_id` | uuid | no | FK → social.usuario | Quién hizo el cambio (llave foránea) |
| `accion` | text | no |  | creada, editada, archivada, reactivada o foto |
| `cambios` | jsonb | no |  | Valores antes y después, en JSON |
| `motivo` | text | sí |  | Por qué |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.cambio_rol`

Cambios de rol de cada cuenta: de qué a qué, quién lo decidió y por qué. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `usuario_id` | uuid | no | FK → social.usuario | Cuenta cuyo rol cambió (llave foránea) |
| `rol_anterior` | text | no |  | Rol que tenía |
| `rol_nuevo` | text | no |  | Rol que recibe |
| `actor_id` | uuid | sí | FK → social.usuario | Administrador que lo decidió (vacío si fue desde la consola) |
| `motivo` | text | no |  | Por qué |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.comunidad`

Comunidad temática; no cambia las reglas de verificación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `nombre` | text | no |  | Nombre único (sin importar mayúsculas), 3 a 60 caracteres |
| `descripcion` | text | no |  | De qué trata |
| `reglas` | text | sí |  | Reglas de convivencia |
| `privacidad` | text | no |  | publica o privada |
| `imagen` | text | sí |  | Archivo de la imagen |
| `creada_por` | uuid | no | FK → social.usuario | Quién la creó (llave foránea) |
| `total_integrantes` | integer | no |  | Número de integrantes, mantenido por trigger |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizada_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `social.declaracion`

Lo que dijo una figura pública, con su fuente. La registra un verificador o administrador

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `figura_id` | uuid | no | FK → social.figura_publica | Figura pública que lo dijo (llave foránea) |
| `texto` | text | no |  | Lo que dijo, textual |
| `dicha_el` | date | no |  | Cuándo lo dijo |
| `tipo` | text | no |  | declaracion o promesa |
| `url_fuente` | text | no |  | Dónde quedó registrado |
| `estado_promesa` | text | sí |  | pendiente, en_curso, cumplida o no_cumplida (solo para promesas) |
| `registrada_por` | uuid | no | FK → social.usuario | Verificador o administrador que la registró (llave foránea) |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.declaracion_etiqueta`

Temas de una declaración, para mostrarla en la página de la tendencia (decisión 16)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `declaracion_id` | uuid | no | FK → social.declaracion, PK | Declaración (llave foránea) |
| `etiqueta_id` | uuid | no | FK → social.etiqueta, PK | Etiqueta (llave foránea) |

### `social.entrega_evento`

Qué consumidor ya procesó cada evento (decisión 18). Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `evento_id` | bigint | no | FK → social.evento_salida, PK | Evento del outbox que se entregó (llave foránea) |
| `consumidor` | text | no | PK | Servicio que lo procesó (grafo o verificación) |
| `entregado_en` | timestamp with time zone | no |  | Fecha y hora en que el consumidor lo procesó |

### `social.etiqueta`

Hashtag, en minúsculas y sin el #

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `nombre` | text | no | UQ | Etiqueta en minúsculas y sin el #, única |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.evento_salida`

Outbox: cada cambio de la red queda como evento en la misma transacción. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `tipo_entidad` | text | no |  | Tipo de lo que cambió (publicación, seguimiento, verificación…) |
| `entidad_id` | text | no |  | Identificador de lo que cambió |
| `tipo_evento` | text | no |  | Qué pasó (creada, retirada, borrada…) |
| `datos` | jsonb | no |  | Datos del evento en JSON, lo que necesita el consumidor para aplicarlo |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.figura_publica`

Figuras públicas de la v1 (10 a 15). Solo a ellas se les guarda partido, porque es público

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `nombre_completo` | text | no | UQ | Nombre completo, único sin tildes ni mayúsculas |
| `cargo` | text | sí |  | Cargo actual |
| `partido` | text | sí |  | Partido (dato público, solo para figuras públicas) |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |
| `url_fuente_cargo` | text | sí |  | Fuente oficial del cargo |
| `cargo_desde` | date | sí |  | Desde cuándo ejerce el cargo |
| `cargo_hasta` | date | sí |  | Hasta cuándo lo ejerció |
| `url_fuente_partido` | text | sí |  | Fuente del partido (obligatoria si hay partido) |
| `foto` | text | sí |  | Archivo de la foto |
| `estado` | text | no |  | activa o archivada |
| `creada_por` | uuid | sí | FK → social.usuario | Quién la registró (llave foránea) |

### `social.integrante`

Quién pertenece a qué comunidad y con qué papel

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `comunidad_id` | uuid | no | FK → social.comunidad, PK | Comunidad (llave foránea) |
| `usuario_id` | uuid | no | FK → social.usuario, PK | Persona (llave foránea) |
| `papel` | text | no |  | integrante, moderador, gestor o administrador |
| `desde` | timestamp with time zone | no |  | Desde cuándo pertenece |

### `social.intento_acceso`

Intentos de inicio de sesión, para limitar los fallos. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `correo` | text | no |  | Correo con el que se intentó entrar |
| `origen` | text | no |  | Huella SHA-256 de la dirección de origen (no se guarda la IP) |
| `exito` | boolean | no |  | Si entró |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.mencion_figura`

Figuras públicas mencionadas en una publicación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `publicacion_id` | uuid | no | FK → social.publicacion, PK | Publicación (llave foránea) |
| `figura_id` | uuid | no | FK → social.figura_publica, PK | Figura mencionada (llave foránea) |

### `social.mencion_usuario`

Personas mencionadas (@) en una publicación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `publicacion_id` | uuid | no | FK → social.publicacion, PK | Publicación (llave foránea) |
| `usuario_id` | uuid | no | FK → social.usuario, PK | Persona mencionada con @ (llave foránea) |

### `social.nombre_anterior`

Nombres de usuario que alguien dejó de usar: siguen siendo suyos

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `nombre` | text | no | PK | Nombre de usuario que se dejó de usar (llave primaria) |
| `usuario_id` | uuid | no | FK → social.usuario | Su dueño (llave foránea) |
| `usado_hasta` | timestamp with time zone | no |  | Cuándo lo cambió |

### `social.propuesta_figura`

Figura sugerida por una persona, pendiente de revisión

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `propuesta_por` | uuid | no | FK → social.usuario | Quién la propuso (llave foránea) |
| `nombre_completo` | text | no |  | Nombre propuesto |
| `cargo` | text | no |  | Cargo propuesto |
| `url_fuente` | text | no |  | Fuente del cargo |
| `nota` | text | sí |  | Comentario de quien propone |
| `estado` | text | no |  | pendiente, aceptada o rechazada |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `resuelta_por` | uuid | sí | FK → social.usuario | Quién la resolvió (llave foránea) |
| `resuelta_en` | timestamp with time zone | sí |  | Cuándo se resolvió |
| `motivo` | text | sí |  | Por qué se aceptó o rechazó |
| `figura_id` | uuid | sí | FK → social.figura_publica | Figura creada al aceptarla (llave foránea) |

### `social.publicacion`

Opinión de un usuario. No se edita ni se borra: solo se retira (decisiones 6 y 11)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `autor_id` | uuid | no | FK → social.usuario | Quién la escribió (llave foránea) |
| `texto` | text | sí |  | Texto de la opinión (hasta 500 caracteres visibles) |
| `responde_a_id` | uuid | sí | FK → social.publicacion | Publicación a la que responde (llave foránea) |
| `comparte_id` | uuid | sí | FK → social.publicacion | Publicación que comparte (llave foránea) |
| `estado` | text | no |  | visible, retirada_por_autor o retirada_por_moderacion |
| `total_respuestas` | integer | no |  | Desnormalizado a propósito (decisión 7); lo mantiene un trigger |
| `total_compartidas` | integer | no |  | Veces que se compartió, mantenido por trigger |
| `total_reacciones` | integer | no |  | Reacciones recibidas, mantenido por trigger |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |
| `comunidad_id` | uuid | sí | FK → social.comunidad | Comunidad donde se publicó (llave foránea) |
| `fijada_en` | timestamp with time zone | sí |  | Cuándo la fijaron arriba en su comunidad |

### `social.publicacion_etiqueta`

Etiquetas (#) de cada publicación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `publicacion_id` | uuid | no | FK → social.publicacion, PK | Publicación (llave foránea) |
| `etiqueta_id` | uuid | no | FK → social.etiqueta, PK | Etiqueta (llave foránea) |

### `social.reaccion`

Me gusta o Útil de una persona sobre una publicación (una por persona)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `publicacion_id` | uuid | no | FK → social.publicacion, PK | Publicación (llave foránea) |
| `usuario_id` | uuid | no | FK → social.usuario, PK | Quién reacciona (llave foránea) |
| `tipo` | text | no |  | me_gusta o util |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `social.seguimiento`

Relación N:M de usuario consigo mismo

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `seguidor_id` | uuid | no | FK → social.usuario, PK | Quién sigue (llave foránea) |
| `seguido_id` | uuid | no | FK → social.usuario, PK | A quién sigue (llave foránea) |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `social.sesion`

Sesiones iniciadas. Solo cambia revocada_en, una vez (al cerrar sesión)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `jti` | uuid | no | PK | Identificador de la sesión (llave primaria), va dentro de la cookie firmada |
| `usuario_id` | uuid | no | FK → social.usuario | Dueño de la sesión (llave foránea) |
| `agente` | text | sí |  | Navegador desde el que se inició |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `vence_en` | timestamp with time zone | no |  | Cuándo vence |
| `revocada_en` | timestamp with time zone | sí |  | Cuándo se cerró (vacío si sigue abierta) |

### `social.solicitud_ingreso`

Solicitud para entrar a una comunidad privada

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `comunidad_id` | uuid | no | FK → social.comunidad | Comunidad privada (llave foránea) |
| `usuario_id` | uuid | no | FK → social.usuario | Quién pide entrar (llave foránea) |
| `mensaje` | text | sí |  | Mensaje de quien pide entrar |
| `estado` | text | no |  | pendiente, aceptada, rechazada o retirada |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `resuelta_por` | uuid | sí | FK → social.usuario | Quién la resolvió (llave foránea) |
| `resuelta_en` | timestamp with time zone | sí |  | Cuándo se resolvió |
| `motivo` | text | sí |  | Por qué |

### `social.tendencia`

Tendencias de cada ventana de tiempo; la historia queda guardada. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `ventana_inicio` | timestamp with time zone | no | UQ | Inicio de la ventana de tiempo |
| `ventana_fin` | timestamp with time zone | no | UQ | Fin de la ventana de tiempo |
| `etiqueta_id` | uuid | no | FK → social.etiqueta, UQ | Etiqueta en tendencia (llave foránea) |
| `total_publicaciones` | integer | no |  | Publicaciones con la etiqueta en la ventana |
| `total_autores` | integer | no |  | Personas distintas que la usaron (mínimo 3) |
| `diversidad` | numeric | no |  | Qué tan poco se siguen entre sí esas personas (0 a 1), calculado en el grafo |
| `puntaje` | numeric | no |  | Puntaje con el que se ordena |
| `posicion` | smallint | no | UQ | Lugar en la lista |
| `calculada_en` | timestamp with time zone | no |  | Cuándo se calculó |

### `social.usuario`

Cuenta de la red. Nunca guarda la contraseña ni un lado político

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `nombre_usuario` | text | no | UQ | Nombre único (@), minúsculas, números y _ |
| `nombre_visible` | text | no |  | Nombre que se muestra |
| `correo` | text | no | UQ | Correo para entrar, único |
| `clave_hash` | text | no |  | Hash argon2id o bcrypt de la contraseña (nunca la contraseña) |
| `rol` | text | no |  | usuario, verificador o admin; solo cambia con su procedimiento |
| `estado` | text | no |  | activo, en_revision, suspendido o desactivada |
| `biografia` | text | sí |  | Presentación corta (hasta 280 caracteres) |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |
| `foto` | text | sí |  | Archivo de la foto |

## Esquema `verificacion`


### `verificacion.afirmacion`

Cifra de una publicación o declaración sobre los 8 indicadores. Solo cambia su estado

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `publicacion_id` | uuid | sí | UQ | Publicación de donde sale la cifra (una de las cuatro fuentes posibles) |
| `declaracion_id` | uuid | sí | UQ | Declaración de una figura pública de donde sale |
| `declaracion_reportada_id` | uuid | sí | UQ | Declaración reportada por un medio de donde sale |
| `posicion` | smallint | no | UQ | Orden de la cifra dentro del texto |
| `texto_citado` | text | no |  | Fragmento exacto del texto con la cifra |
| `codigo_indicador` | text | sí |  | Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping) |
| `variante` | text | sí |  | Variante del indicador (anual, mensual, tasa, conteo…) |
| `periodo_desde` | text | sí |  | Primer periodo al que se refiere |
| `periodo_hasta` | text | sí |  | Último periodo al que se refiere |
| `territorio` | text | sí |  | national o código del departamento |
| `valor_dicho` | numeric | sí |  | El número que dijo el texto |
| `unidad_dicha` | text | sí |  | La unidad que dijo el texto |
| `comparacion` | text | sí |  | nivel, variacion_porcentual o variacion_puntos |
| `confianza_extraccion` | numeric | no |  | Confianza de la lectura (0 a 1) |
| `trabajo_ia_id` | uuid | sí |  | Primera lectura de IA |
| `estado` | text | no |  | extraida, no_verificable, verificada o requiere_revision |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `trabajo_ia_2_id` | uuid | sí |  | Segunda lectura de IA (otro proveedor) |
| `consenso` | text | sí |  | Resultado de comparar las dos lecturas (decisión 26) |
| `direccion` | text | sí |  | Si el texto dice que el indicador subió o bajó; nulo si no lo dice |
| `fragmento_enlace_id` | uuid | sí | FK → verificacion.fragmento_enlace, UQ | Fragmento de un enlace analizado de donde sale |

### `verificacion.consejo`

Consejos de lectura por motivo, trampa, conclusión o estado; neutrales y sin cifras

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `origen` | text | no | PK | Qué lo dispara: motivo, prueba, conclusion, estado o general |
| `referencia` | text | no | PK | Código del motivo, prueba, conclusión o estado |
| `para_entenderlo` | text | no |  | Explicación neutral |
| `pasos` | text[] | no |  | Pasos para comprobarlo por cuenta propia |

### `verificacion.consulta_externa`

Consultas a verificaciones de otros medios (sin su calificación), una por afirmación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `afirmacion_id` | uuid | no | FK → verificacion.afirmacion, PK | Afirmación consultada (llave primaria y foránea) |
| `consultada_en` | timestamp with time zone | no |  | Cuándo se consultó |
| `total` | smallint | no |  | Verificaciones de otros medios encontradas |

### `verificacion.enlace`

Enlace o texto pegado que alguien pidió analizar: solo metadatos declarados y huella, nunca el cuerpo. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `url` | text | sí |  | Dirección analizada |
| `dominio` | text | sí |  | Dominio del sitio |
| `titulo` | text | sí |  | Título declarado por la página |
| `sitio` | text | sí |  | Nombre del sitio |
| `autor_declarado` | text | sí |  | Autor que declara la página |
| `publicado_declarado` | text | sí |  | Fecha que declara la página |
| `fecha_referencia` | date | no |  | Fecha que se usa para buscar el dato oficial |
| `huella` | text | no |  | Huella del contenido (el cuerpo no se guarda) |
| `solicitado_por` | uuid | no |  | Quién pidió el análisis (llave foránea) |
| `estado` | text | no |  | con_cifras o sin_cifras |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `verificacion.entrega_evento`

Qué consumidor ya procesó cada evento del outbox de verificación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `evento_id` | bigint | no | FK → verificacion.evento_salida, PK | Evento del outbox que se entregó (llave foránea) |
| `consumidor` | text | no | PK | Servicio que lo procesó (grafo o verificación) |
| `entregado_en` | timestamp with time zone | no |  | Fecha y hora en que el consumidor lo procesó |

### `verificacion.evento_salida`

Outbox de verificación: verificaciones publicadas y fragmentos de enlaces

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `tipo_entidad` | text | no |  | Tipo de lo que cambió (publicación, seguimiento, verificación…) |
| `entidad_id` | text | no |  | Identificador de lo que cambió |
| `tipo_evento` | text | no |  | Qué pasó (creada, retirada, borrada…) |
| `datos` | jsonb | no |  | Datos del evento en JSON, lo que necesita el consumidor para aplicarlo |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `verificacion.evidencia`

Observaciones oficiales que respaldan una verificación. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `verificacion_id` | uuid | no | FK → verificacion.verificacion, PK | Verificación (llave foránea) |
| `observacion_id` | uuid | no | PK | Observación oficial usada |
| `rol` | text | no |  | citada, completa o contraste |

### `verificacion.fragmento_enlace`

Cita corta con cifras de un enlace analizado: el único texto que se guarda. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `enlace_id` | uuid | no | FK → verificacion.enlace, UQ | Enlace (llave foránea) |
| `posicion` | smallint | no | UQ | Orden dentro del enlace |
| `texto` | text | no |  | Cita corta con cifras |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `verificacion.guia_redactada`

Guía redactada por IA a partir de las reglas; solo se publica si el juez la consideró neutral. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `afirmacion_id` | uuid | no | FK → verificacion.afirmacion, PK | Afirmación (llave foránea) |
| `version_prompt` | text | no | PK | Versión del prompt |
| `texto` | text | no |  | Guía redactada |
| `trabajo_ia_id` | uuid | no |  | Trabajo que la redactó |
| `trabajo_juez_id` | uuid | sí |  | Trabajo que juzgó su neutralidad |
| `neutral` | boolean | sí |  | Si el juez la consideró neutral (solo así se publica) |
| `motivo_juez` | text | sí |  | Explicación del juez |
| `creada_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `verificacion.motivo_sin_dato`

Por qué el motor no encontró un dato comparable (lo decide el motor de reglas)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `codigo` | text | no | PK | Código del motivo (llave primaria) |
| `descripcion` | text | no |  | Explicación para mostrar |

### `verificacion.palabra_clave`

Palabras de los 8 indicadores para el filtro previo sin IA

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `codigo_indicador` | text | no | PK | Código del indicador (inflation, unemployment, minimum_wage, public_debt, homicides, theft, extortion, kidnapping) |
| `palabra` | text | no | PK | Palabra que delata el indicador en un texto |

### `verificacion.procesamiento`

Resultado de pasar un texto por el filtro previo y la extracción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `origen_tipo` | text | no | PK | publicacion, declaracion, declaracion_reportada o fragmento_enlace |
| `origen_id` | uuid | no | PK | Identificador del texto procesado |
| `resultado` | text | no |  | sin_cifras, sin_afirmaciones, con_afirmaciones o fallido |
| `procesado_en` | timestamp with time zone | no |  | Cuándo se procesó |

### `verificacion.prompt_vigente`

Versión de cada prompt cuya salida se publica

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `tipo` | text | no | PK | Tipo de prompt (llave primaria) |
| `version` | text | no |  | Versión vigente (tipo.vN) |
| `desde` | timestamp with time zone | no |  | Desde cuándo |

### `verificacion.prueba_robustez`

Pruebas que se aplican a cada afirmación para encontrar brechas de contexto

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `codigo` | text | no | PK | Código de la prueba (llave primaria) |
| `nombre` | text | no |  | Nombre corto |
| `descripcion` | text | no |  | Qué revisa |

### `verificacion.resultado_prueba`

Resultado de cada prueba de robustez en una verificación. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `verificacion_id` | uuid | no | FK → verificacion.verificacion, PK | Verificación (llave foránea) |
| `codigo_prueba` | text | no | FK → verificacion.prueba_robustez, PK | Prueba aplicada (llave foránea) |
| `resultado` | text | no |  | sin_brecha, con_brecha o no_aplica |
| `detalle` | text | sí |  | Detalle del resultado |

### `verificacion.revision_humana`

Revisión de una verificación por un verificador. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `verificacion_id` | uuid | no | FK → verificacion.verificacion | Verificación revisada (llave foránea) |
| `revisor_id` | uuid | no |  | Verificador (debe tener ese rol) |
| `decision` | text | no |  | confirmada o corregida |
| `motivo` | text | no |  | Por qué |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `verificacion.verificacion`

Conclusión versionada; la vigente es la de mayor versión. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `afirmacion_id` | uuid | no | FK → verificacion.afirmacion, UQ | Afirmación verificada (llave foránea) |
| `version` | smallint | no | UQ | Versión de la conclusión: la vigente es la mayor |
| `codigo_serie` | text | sí |  | Serie oficial usada (vacía si no hay dato comparable) |
| `conclusion` | text | no |  | se_sostiene, se_debilita, se_invierte o sin_dato_comparable |
| `explicacion` | text | no |  | Explicación; un trigger rechaza cifras que no estén en la evidencia |
| `explicacion_validada` | boolean | no |  | Si la explicación pasó el validador de cifras |
| `version_motor` | text | no |  | Versión del motor de reglas que la produjo |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `motivo_sin_dato` | text | sí | FK → verificacion.motivo_sin_dato | Por qué no hubo dato comparable (llave foránea) |

### `verificacion.verificacion_externa`

Verificación relacionada publicada por otro medio: medio, título y enlace; nunca su calificación

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `afirmacion_id` | uuid | no | FK → verificacion.consulta_externa, PK | Afirmación (llave foránea) |
| `posicion` | smallint | no | PK | Orden |
| `medio` | text | no |  | Medio que la publicó |
| `titulo` | text | no |  | Título |
| `url` | text | no |  | Enlace |
| `publicada_en` | date | sí |  | Cuándo se publicó |

## Esquema `ia`


### `ia.credencial`

Cuentas del proveedor de IA por alias. No hay columna para la llave secreta

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `alias` | text | no | PK | Nombre de la cuenta del proveedor (llave primaria). La llave secreta vive en .env, nunca en la base |
| `proveedor` | text | no |  | Proveedor de IA de la cuenta (groq, gemini, openrouter) |
| `habilitada` | boolean | no |  | Si la cuenta se puede usar |
| `pausada_hasta` | timestamp with time zone | sí |  | Hasta cuándo no se usa por haber alcanzado el límite del proveedor |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `ia.intento`

Historial de llamadas al proveedor: cuenta, modelo, tokens y resultado. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `trabajo_id` | uuid | no | FK → ia.trabajo, PK | Trabajo de IA al que pertenece el intento (llave foránea) |
| `numero` | smallint | no | PK | Número del intento dentro del trabajo (1, 2, 3…) |
| `credencial_alias` | text | no | FK → ia.credencial | Cuenta del proveedor que se usó (llave foránea) |
| `modelo` | text | no |  | Modelo de IA que respondió |
| `resultado` | text | no |  | ok, limite_alcanzado, error_proveedor o salida_invalida |
| `tokens_entrada` | integer | sí |  | Tokens enviados al modelo |
| `tokens_salida` | integer | sí |  | Tokens que devolvió el modelo |
| `error` | text | sí |  | Mensaje de error, si lo hubo |
| `iniciado_en` | timestamp with time zone | no |  | Cuándo empezó la llamada |
| `terminado_en` | timestamp with time zone | no |  | Cuándo terminó la llamada |

### `ia.trabajo`

Cola de trabajos de IA. La salida solo se guarda después de validar su formato

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `tipo` | text | no |  | Qué se le pide a la IA (extraer_afirmaciones, agrupar_temas, redactar_guia…) |
| `version_prompt` | text | no |  | Versión del prompt usada |
| `entrada` | jsonb | no |  | Texto o datos de entrada en JSON |
| `huella_entrada` | text | no |  | Huella SHA-256 de la entrada: evita pagar dos veces el mismo trabajo |
| `estado` | text | no |  | en_cola, en_curso, terminado o fallido |
| `salida` | jsonb | sí |  | Respuesta del modelo ya validada, en JSON |
| `proximo_intento_en` | timestamp with time zone | no |  | Cuándo se puede volver a intentar si falló |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `terminado_en` | timestamp with time zone | sí |  | Cuándo quedó terminado o fallido |
| `proveedor` | text | sí |  | Proveedor exigido (consenso); nulo si cualquiera sirve |

## Esquema `temas`


### `temas.articulo`

Artículo de un medio. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `medio_id` | uuid | no | FK → temas.medio | Medio que lo publicó (llave foránea) |
| `url` | text | no | UQ | Dirección del artículo, única |
| `titulo` | text | no |  | Título |
| `resumen` | text | sí |  | Resumen que publica el medio |
| `texto` | text | sí |  | Texto, si el canal lo trae |
| `publicado_en` | timestamp with time zone | no |  | Cuándo se publicó |
| `huella` | text | no |  | Huella para no guardar el mismo artículo dos veces |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `temas.declaracion_reportada`

Declaración con cifras como la reporta un medio, con la cita exacta. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `articulo_id` | uuid | no | FK → temas.articulo, UQ | Artículo donde aparece (llave foránea) |
| `actor` | text | no |  | Quién lo dijo, como lo nombra el medio |
| `figura_id` | uuid | sí |  | Figura pública, si se reconoce (llave foránea) |
| `texto_citado` | text | no | UQ | Cita exacta con al menos una cifra; un trigger exige que esté en el artículo |
| `trabajo_ia_id` | uuid | sí |  | Trabajo de IA que la extrajo |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `temas.entrega_evento`

Qué consumidor ya procesó cada evento del outbox de temas

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `evento_id` | bigint | no | FK → temas.evento_salida, PK | Evento del outbox que se entregó (llave foránea) |
| `consumidor` | text | no | PK | Servicio que lo procesó (grafo o verificación) |
| `entregado_en` | timestamp with time zone | no |  | Fecha y hora en que el consumidor lo procesó |

### `temas.evento_salida`

Outbox de temas: eventos que leen otros servicios (declaraciones reportadas)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | bigint | no | PK | Identificador de la fila (llave primaria) |
| `tipo_entidad` | text | no |  | Tipo de lo que cambió (publicación, seguimiento, verificación…) |
| `entidad_id` | text | no |  | Identificador de lo que cambió |
| `tipo_evento` | text | no |  | Qué pasó (creada, retirada, borrada…) |
| `datos` | jsonb | no |  | Datos del evento en JSON, lo que necesita el consumidor para aplicarlo |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `temas.imagen_tema`

Imagen de Unsplash de un tema del día, con su crédito; fila sin url si no se encontró. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `tema_id` | uuid | no | FK → temas.tema, PK | Tema del día (llave foránea) |
| `consulta` | text | no |  | Palabras con las que se buscó la imagen |
| `proveedor_id` | text | sí |  | Identificador de la foto en Unsplash |
| `url` | text | sí |  | Dirección de la imagen (vacía si no se encontró) |
| `autor` | text | sí |  | Autor de la foto, para el crédito |
| `url_autor` | text | sí |  | Perfil del autor |
| `url_foto` | text | sí |  | Página de la foto |
| `color` | text | sí |  | Color dominante, para mostrar mientras carga |
| `buscada_en` | timestamp with time zone | no |  | Cuándo se buscó |
| `version` | text | no | PK | Versión de la búsqueda |

### `temas.medio`

Medios de noticias registrados, con su canal (RSS o GDELT)

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `nombre` | text | no | UQ | Nombre del medio, único |
| `url_sitio` | text | no |  | Sitio web |
| `canal` | text | no |  | rss o gdelt |
| `url_canal` | text | no |  | Dirección del canal |
| `habilitado` | boolean | no |  | Si se leen sus noticias |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |
| `actualizado_en` | timestamp with time zone | no |  | Fecha y hora del último cambio (la pone un trigger) |

### `temas.tema`

Tema del día de una ventana. Lo agrupa la IA; los conteos y el orden los pone la base. Solo inserción

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `id` | uuid | no | PK | Identificador de la fila (llave primaria) |
| `ventana_inicio` | timestamp with time zone | no | UQ | Inicio de la ventana de noticias |
| `ventana_fin` | timestamp with time zone | no | UQ | Fin de la ventana de noticias |
| `titulo` | text | no |  | Título del tema (sin cifras, lo exige un CHECK) |
| `etiqueta` | text | no |  | Etiqueta corta |
| `total_articulos` | integer | no |  | Artículos del tema, los cuenta la base |
| `total_medios` | integer | no |  | Medios distintos que lo cubren, los cuenta la base |
| `posicion` | smallint | no | UQ | Orden en la lista, lo pone la base |
| `trabajo_ia_id` | uuid | sí |  | Trabajo de IA que agrupó los artículos |
| `creado_en` | timestamp with time zone | no |  | Fecha y hora en que se creó la fila |

### `temas.tema_articulo`

Artículos que forman cada tema del día

| Columna | Tipo | Nulo | Llave | Descripción |
|---|---|---|---|---|
| `tema_id` | uuid | no | FK → temas.tema, PK | Tema (llave foránea) |
| `articulo_id` | uuid | no | FK → temas.articulo, PK | Artículo (llave foránea) |
