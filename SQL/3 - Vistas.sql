-- ============================================================
-- VISTA 01: CARTELERA DE PELICULAS
-- Muestra las peliculas activas junto con sus generos.
-- ============================================================

CREATE OR REPLACE VIEW VW_CARTELERA_G8 AS
SELECT
    p.ID_PELICULA,
    p.TITULO,
    p.SINOPSIS,
    p.DURACION,
    p.CLASIFICACION,
    p.FECHAESTRENO,
    p.IDIOMA,
    p.URLPOSTER,
    p.URLTRAILER,
    (
        SELECT LISTAGG(g.NOMBRE, ', ')
        WITHIN GROUP (ORDER BY g.NOMBRE)
        FROM PELICULA_GENERO_TB pg
        INNER JOIN GENERO_TB g
            ON pg.ID_GENERO = g.ID_GENERO
        WHERE pg.ID_PELICULA = p.ID_PELICULA
    ) AS GENEROS
FROM PELICULA_TB p
WHERE p.ESTADO = 1;


-- ============================================================
-- VISTA 02: FUNCIONES DISPONIBLES
-- Muestra las funciones futuras con su pelicula, sala y cine.
-- ============================================================

CREATE OR REPLACE VIEW VW_FUNCIONES_DISPONIBLES_G8 AS
SELECT
    f.ID_FUNCION,
    f.ID_PELICULA,
    p.TITULO,
    f.ID_SALA,
    s.NOMBRE AS SALA,
    c.ID_CINE,
    c.NOMBRE AS CINE,
    f.HORAINICIO,
    f.HORAFIN,
    f.IDIOMA,
    f.FORMATO
FROM FUNCION_TB f
INNER JOIN PELICULA_TB p
    ON f.ID_PELICULA = p.ID_PELICULA
INNER JOIN SALA_TB s
    ON f.ID_SALA = s.ID_SALA
INNER JOIN CINE_TB c
    ON s.ID_CINE = c.ID_CINE
WHERE f.HORAINICIO > LOCALTIMESTAMP
AND p.ESTADO = 1
AND c.ESTADO = 1;


-- ============================================================
-- VISTA 03: ASIENTOS DISPONIBLES
-- Identifica los asientos sin boletos registrados por funcion.
-- ============================================================

CREATE OR REPLACE VIEW VW_ASIENTOS_DISPONIBLES_G8 AS
SELECT
    f.ID_FUNCION,
    a.ID_ASIENTO,
    a.ID_SALA,
    a.FILA,
    a.NUMERO,
    a.TIPOASIENTO
FROM VW_FUNCIONES_DISPONIBLES_G8 f
INNER JOIN ASIENTO_TB a
    ON f.ID_SALA = a.ID_SALA
WHERE NOT EXISTS (
    SELECT 1
    FROM BOLETO_TB b
    WHERE b.ID_FUNCION = f.ID_FUNCION
    AND b.ID_ASIENTO = a.ID_ASIENTO
);


-- ============================================================
-- VISTA 04: ASIENTOS OCUPADOS
-- Muestra los asientos asociados a boletos registrados.
-- ============================================================

CREATE OR REPLACE VIEW VW_ASIENTOS_OCUPADOS_G8 AS
SELECT
    b.ID_BOLETO,
    b.ID_FUNCION,
    b.ID_ORDEN,
    a.ID_ASIENTO,
    a.ID_SALA,
    a.FILA,
    a.NUMERO,
    a.TIPOASIENTO,
    o.ESTADO AS ESTADO_ORDEN
FROM BOLETO_TB b
INNER JOIN ASIENTO_TB a
    ON b.ID_ASIENTO = a.ID_ASIENTO
INNER JOIN ORDEN_TB o
    ON b.ID_ORDEN = o.ID_ORDEN;


-- ============================================================
-- VISTA 05: INFORMACION DE CLIENTES
-- Muestra los datos de los clientes y sus roles.
-- No incluye contrasennas por motivos de seguridad.
-- ============================================================

CREATE OR REPLACE VIEW VW_CLIENTES_G8 AS
SELECT
    c.ID_CLIENTE,
    c.NOMBRE,
    c.APELLIDOPATERNO,
    c.APELLIDOMATERNO,
    c.CORREO,
    c.TELEFONO,
    c.FECHAREGISTRO,
    c.ID_ROL,
    r.ROL
FROM CLIENTE_TB c
LEFT JOIN ROL_TB r
    ON c.ID_ROL = r.ID_ROL;


-- ============================================================
-- VISTA 06: DETALLE DE ORDENES
-- Muestra las ordenes, clientes, montos y promociones.
-- ============================================================

CREATE OR REPLACE VIEW VW_DETALLE_ORDEN_G8 AS
SELECT
    o.ID_ORDEN,
    o.ID_CLIENTE,
    c.NOMBRE || ' ' || c.APELLIDOPATERNO AS CLIENTE,
    o.FECHAORDEN,
    o.ESTADO,
    o.SUBTOTAL,
    o.DESCUENTO,
    o.TOTAL,
    o.ID_PROMOCION,
    p.CODIGO AS CODIGO_PROMOCION,
    p.NOMBRE AS PROMOCION
FROM ORDEN_TB o
INNER JOIN CLIENTE_TB c
    ON o.ID_CLIENTE = c.ID_CLIENTE
LEFT JOIN PROMOCION_TB p
    ON o.ID_PROMOCION = p.ID_PROMOCION;


-- ============================================================
-- VISTA 07: DETALLE DE BOLETOS
-- Muestra la informacion necesaria para el boleto digital.
-- ============================================================

CREATE OR REPLACE VIEW VW_BOLETOS_G8 AS
SELECT
    b.ID_BOLETO,
    b.ID_ORDEN,
    b.ID_FUNCION,
    p.TITULO AS PELICULA,
    c.NOMBRE AS CINE,
    s.NOMBRE AS SALA,
    f.HORAINICIO,
    f.HORAFIN,
    f.FORMATO,
    f.IDIOMA,
    a.FILA,
    a.NUMERO AS NUMERO_ASIENTO,
    b.TIPOBOLETO,
    b.PRECIO
FROM BOLETO_TB b
INNER JOIN FUNCION_TB f
    ON b.ID_FUNCION = f.ID_FUNCION
INNER JOIN PELICULA_TB p
    ON f.ID_PELICULA = p.ID_PELICULA
INNER JOIN SALA_TB s
    ON f.ID_SALA = s.ID_SALA
INNER JOIN CINE_TB c
    ON s.ID_CINE = c.ID_CINE
INNER JOIN ASIENTO_TB a
    ON b.ID_ASIENTO = a.ID_ASIENTO;


-- ============================================================
-- VISTA 08: INFORMACION DE PAGOS
-- Relaciona los pagos con sus respectivas ordenes.
-- ============================================================

CREATE OR REPLACE VIEW VW_PAGOS_G8 AS
SELECT
    p.ID_PAGO,
    p.ID_ORDEN,
    o.ID_CLIENTE,
    p.MONTO,
    p.FECHAPAGO,
    p.METODOPAGO,
    p.REFERENCIATRANSACCION,
    p.ESTADO AS ESTADO_PAGO,
    o.TOTAL AS TOTAL_ORDEN,
    o.ESTADO AS ESTADO_ORDEN
FROM PAGO_TB p
INNER JOIN ORDEN_TB o
    ON p.ID_ORDEN = o.ID_ORDEN;


-- ============================================================
-- VISTA 09: PRODUCTOS DE DULCERIA
-- Muestra los alimentos disponibles y sus categorias.
-- ============================================================

CREATE OR REPLACE VIEW VW_DULCERIA_G8 AS
SELECT
    a.ID_ALIMENTO,
    a.ID_CATEGORIA,
    c.NOMBRE AS CATEGORIA,
    a.NOMBRE AS ALIMENTO,
    a.DESCRIPCION,
    a.PRECIO,
    a.URLIMAGEN,
    a.DISPONIBLE
FROM ALIMENTO_TB a
LEFT JOIN CATEGORIAALIMENTO_TB c
    ON a.ID_CATEGORIA = c.ID_CATEGORIA
WHERE a.DISPONIBLE = 1;


-- ============================================================
-- VISTA 10: PROMOCIONES VIGENTES
-- Muestra las promociones activas dentro de su vigencia.
-- ============================================================

CREATE OR REPLACE VIEW VW_PROMOCIONES_VIGENTES_G8 AS
SELECT
    ID_PROMOCION,
    CODIGO,
    NOMBRE,
    PORCENTAJEDESCUENTO,
    FECHAINICIO,
    FECHAFIN,
    ESTADO
FROM PROMOCION_TB
WHERE ESTADO = 1
AND (
    FECHAINICIO IS NULL
    OR FECHAINICIO <= LOCALTIMESTAMP
)
AND (
    FECHAFIN IS NULL
    OR FECHAFIN >= LOCALTIMESTAMP
);


-- ============================================================
-- VERIFICACION DE LAS VISTAS CREADAS
-- ============================================================

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'VIEW'
AND OBJECT_NAME LIKE 'VW%G8'
ORDER BY OBJECT_NAME;


-- ============================================================
-- CONTEO DE VISTAS DEL PROYECTO
-- ============================================================

SELECT COUNT(*) AS TOTAL_VISTAS
FROM USER_VIEWS
WHERE VIEW_NAME LIKE 'VW%G8';


-- ============================================================
-- VERIFICACION DE ERRORES
-- ============================================================

SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE TYPE = 'VIEW'
ORDER BY NAME, SEQUENCE;


-- ============================================================
-- PRUEBAS INDIVIDUALES DE LAS VISTAS
-- ============================================================

SELECT * FROM VW_CARTELERA_G8;

SELECT * FROM VW_FUNCIONES_DISPONIBLES_G8;

SELECT * FROM VW_ASIENTOS_DISPONIBLES_G8;

SELECT * FROM VW_ASIENTOS_OCUPADOS_G8;

SELECT * FROM VW_CLIENTES_G8;

SELECT * FROM VW_DETALLE_ORDEN_G8;

SELECT * FROM VW_BOLETOS_G8;

SELECT * FROM VW_PAGOS_G8;

SELECT * FROM VW_DULCERIA_G8;

SELECT * FROM VW_PROMOCIONES_VIGENTES_G8;

