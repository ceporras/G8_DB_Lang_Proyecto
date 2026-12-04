-- ============================================================
-- FUNCION 01: VALIDAR DISPONIBILIDAD DE ASIENTO
-- Retorna 1 si esta disponible y 0 si no esta disponible.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_ASIENTO_DISPONIBLE (
    p_id_funcion IN FUNCION_TB.ID_FUNCION%TYPE,
    p_id_asiento IN ASIENTO_TB.ID_ASIENTO%TYPE
)
RETURN NUMBER
IS
    v_cantidad NUMBER;
BEGIN

    SELECT COUNT(*)
    INTO v_cantidad
    FROM VW_ASIENTOS_DISPONIBLES_G8
    WHERE ID_FUNCION = p_id_funcion
    AND ID_ASIENTO = p_id_asiento;

    IF v_cantidad > 0 THEN
        RETURN 1;
    ELSE
        RETURN 0;
    END IF;

END FN_ASIENTO_DISPONIBLE;
/


-- ============================================================
-- FUNCION 02: CANTIDAD DE ASIENTOS LIBRES
-- Retorna la cantidad de asientos disponibles de una funcion.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_CANTIDAD_ASIENTOS_LIBRES (
    p_id_funcion IN FUNCION_TB.ID_FUNCION%TYPE
)
RETURN NUMBER
IS
    v_cantidad NUMBER;
BEGIN

    SELECT COUNT(*)
    INTO v_cantidad
    FROM VW_ASIENTOS_DISPONIBLES_G8
    WHERE ID_FUNCION = p_id_funcion;

    RETURN v_cantidad;

END FN_CANTIDAD_ASIENTOS_LIBRES;
/


-- ============================================================
-- FUNCION 03: PORCENTAJE DE OCUPACION
-- Calcula el porcentaje de asientos ocupados de una funcion.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_PORCENTAJE_OCUPACION (
    p_id_funcion IN FUNCION_TB.ID_FUNCION%TYPE
)
RETURN NUMBER
IS
    v_total_asientos NUMBER;
    v_asientos_ocupados NUMBER;
BEGIN

    SELECT COUNT(*)
    INTO v_total_asientos
    FROM ASIENTO_TB a
    INNER JOIN FUNCION_TB f
        ON a.ID_SALA = f.ID_SALA
    WHERE f.ID_FUNCION = p_id_funcion;

    SELECT COUNT(*)
    INTO v_asientos_ocupados
    FROM BOLETO_TB
    WHERE ID_FUNCION = p_id_funcion;

    IF v_total_asientos = 0 THEN
        RETURN 0;
    END IF;

    RETURN ROUND(
        (v_asientos_ocupados / v_total_asientos) * 100,
        2
    );

END FN_PORCENTAJE_OCUPACION;
/


-- ============================================================
-- FUNCION 04: VALIDAR PROMOCION
-- Retorna 1 si el codigo promocional esta vigente.
-- Retorna 0 si no existe, esta inactivo o vencido.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_PROMOCION_VALIDA (
    p_codigo IN PROMOCION_TB.CODIGO%TYPE
)
RETURN NUMBER
IS
    v_cantidad NUMBER;
BEGIN

    SELECT COUNT(*)
    INTO v_cantidad
    FROM VW_PROMOCIONES_VIGENTES_G8
    WHERE CODIGO = TRIM(p_codigo);

    IF v_cantidad > 0 THEN
        RETURN 1;
    ELSE
        RETURN 0;
    END IF;

END FN_PROMOCION_VALIDA;
/


-- ============================================================
-- FUNCION 05: PORCENTAJE DE DESCUENTO
-- Retorna el porcentaje de una promocion vigente.
-- Si la promocion no es valida, retorna 0.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_PORCENTAJE_DESCUENTO (
    p_codigo IN PROMOCION_TB.CODIGO%TYPE
)
RETURN NUMBER
IS
    v_porcentaje PROMOCION_TB.PORCENTAJEDESCUENTO%TYPE;
BEGIN

    SELECT PORCENTAJEDESCUENTO
    INTO v_porcentaje
    FROM VW_PROMOCIONES_VIGENTES_G8
    WHERE CODIGO = TRIM(p_codigo);

    RETURN v_porcentaje;

EXCEPTION

    WHEN NO_DATA_FOUND THEN
        RETURN 0;

END FN_PORCENTAJE_DESCUENTO;
/


-- ============================================================
-- FUNCION 06: SUBTOTAL DE BOLETOS
-- Suma el precio de todos los boletos de una orden.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_SUBTOTAL_BOLETOS (
    p_id_orden IN ORDEN_TB.ID_ORDEN%TYPE
)
RETURN NUMBER
IS
    v_subtotal NUMBER;
BEGIN

    SELECT NVL(SUM(PRECIO), 0)
    INTO v_subtotal
    FROM BOLETO_TB
    WHERE ID_ORDEN = p_id_orden;

    RETURN v_subtotal;

END FN_SUBTOTAL_BOLETOS;
/


-- ============================================================
-- FUNCION 07: SUBTOTAL DE ALIMENTOS
-- Calcula el costo de los alimentos de una orden.
-- Multiplica la cantidad por el precio unitario.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_SUBTOTAL_ALIMENTOS (
    p_id_orden IN ORDEN_TB.ID_ORDEN%TYPE
)
RETURN NUMBER
IS
    v_subtotal NUMBER;
BEGIN

    SELECT NVL(SUM(CANTIDAD * PRECIOUNITARIO), 0)
    INTO v_subtotal
    FROM COMPRAALIMENTO_TB
    WHERE ID_ORDEN = p_id_orden;

    RETURN v_subtotal;

END FN_SUBTOTAL_ALIMENTOS;
/


-- ============================================================
-- FUNCION 08: SUBTOTAL DE LA ORDEN
-- Suma el subtotal de boletos y alimentos.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_SUBTOTAL_ORDEN (
    p_id_orden IN ORDEN_TB.ID_ORDEN%TYPE
)
RETURN NUMBER
IS
    v_subtotal_boletos NUMBER;
    v_subtotal_alimentos NUMBER;
BEGIN

    v_subtotal_boletos :=
        FN_SUBTOTAL_BOLETOS(p_id_orden);

    v_subtotal_alimentos :=
        FN_SUBTOTAL_ALIMENTOS(p_id_orden);

    RETURN ROUND(
        v_subtotal_boletos + v_subtotal_alimentos,
        2
    );

END FN_SUBTOTAL_ORDEN;
/


-- ============================================================
-- FUNCION 09: DESCUENTO DE LA ORDEN
-- Calcula el monto de descuento segun la promocion vigente.
-- Para ordenes pendientes utiliza el subtotal calculado.
-- Para otras ordenes conserva el descuento registrado.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_DESCUENTO_ORDEN (
    p_id_orden IN ORDEN_TB.ID_ORDEN%TYPE
)
RETURN NUMBER
IS
    v_id_promocion ORDEN_TB.ID_PROMOCION%TYPE;
    v_estado ORDEN_TB.ESTADO%TYPE;
    v_descuento_registrado ORDEN_TB.DESCUENTO%TYPE;
    v_porcentaje NUMBER;
    v_subtotal NUMBER;
BEGIN

    SELECT ID_PROMOCION, ESTADO, DESCUENTO
    INTO v_id_promocion, v_estado, v_descuento_registrado
    FROM ORDEN_TB
    WHERE ID_ORDEN = p_id_orden;

    IF v_estado <> 'PENDIENTE' THEN
        RETURN v_descuento_registrado;
    END IF;

    IF v_id_promocion IS NULL THEN
        RETURN 0;
    END IF;

    SELECT NVL(MAX(PORCENTAJEDESCUENTO), 0)
    INTO v_porcentaje
    FROM VW_PROMOCIONES_VIGENTES_G8
    WHERE ID_PROMOCION = v_id_promocion;

    v_subtotal := FN_SUBTOTAL_ORDEN(p_id_orden);

    RETURN ROUND(
        v_subtotal * (v_porcentaje / 100),
        2
    );

EXCEPTION

    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(
            -20101,
            'La orden indicada no existe.'
        );

END FN_DESCUENTO_ORDEN;
/


-- ============================================================
-- FUNCION 10: TOTAL DE LA ORDEN
-- Calcula el subtotal menos el descuento.
-- Conserva el total registrado de ordenes no pendientes.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_TOTAL_ORDEN (
    p_id_orden IN ORDEN_TB.ID_ORDEN%TYPE
)
RETURN NUMBER
IS
    v_estado ORDEN_TB.ESTADO%TYPE;
    v_total_registrado ORDEN_TB.TOTAL%TYPE;
    v_subtotal NUMBER;
    v_descuento NUMBER;
BEGIN

    SELECT ESTADO, TOTAL
    INTO v_estado, v_total_registrado
    FROM ORDEN_TB
    WHERE ID_ORDEN = p_id_orden;

    IF v_estado <> 'PENDIENTE' THEN
        RETURN v_total_registrado;
    END IF;

    v_subtotal := FN_SUBTOTAL_ORDEN(p_id_orden);

    v_descuento := FN_DESCUENTO_ORDEN(p_id_orden);

    RETURN ROUND(
        GREATEST(v_subtotal - v_descuento, 0),
        2
    );

EXCEPTION

    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(
            -20102,
            'La orden indicada no existe.'
        );

END FN_TOTAL_ORDEN;
/


-- ============================================================
-- FUNCION 11: SALDO PENDIENTE
-- Calcula el saldo restante de una orden.
-- Solo considera pagos activos con ESTADO = 1.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_SALDO_PENDIENTE (
    p_id_orden IN ORDEN_TB.ID_ORDEN%TYPE
)
RETURN NUMBER
IS
    v_total NUMBER;
    v_total_pagado NUMBER;
BEGIN

    v_total := FN_TOTAL_ORDEN(p_id_orden);

    SELECT NVL(SUM(MONTO), 0)
    INTO v_total_pagado
    FROM PAGO_TB
    WHERE ID_ORDEN = p_id_orden
    AND ESTADO = 1;

    RETURN ROUND(
        GREATEST(v_total - v_total_pagado, 0),
        2
    );

END FN_SALDO_PENDIENTE;
/


-- ============================================================
-- FUNCION 12: DISPONIBILIDAD DE FUNCION
-- Retorna 1 si la funcion esta disponible para compras.
-- Valida que sea futura y tenga asientos libres.
-- ============================================================

CREATE OR REPLACE FUNCTION FN_FUNCION_DISPONIBLE (
    p_id_funcion IN FUNCION_TB.ID_FUNCION%TYPE
)
RETURN NUMBER
IS
    v_cantidad NUMBER;
    v_asientos_libres NUMBER;
BEGIN

    SELECT COUNT(*)
    INTO v_cantidad
    FROM VW_FUNCIONES_DISPONIBLES_G8
    WHERE ID_FUNCION = p_id_funcion;

    IF v_cantidad = 0 THEN
        RETURN 0;
    END IF;

    v_asientos_libres :=
        FN_CANTIDAD_ASIENTOS_LIBRES(p_id_funcion);

    IF v_asientos_libres > 0 THEN
        RETURN 1;
    ELSE
        RETURN 0;
    END IF;

END FN_FUNCION_DISPONIBLE;
/


-- ============================================================
-- FUNCION 13: DISPONIBILIDAD DE FUNCION
-- ============================================================

CREATE OR REPLACE FUNCTION FN_GETALL_PELICULA
RETURN SYS_REFCURSOR AS
    v_cursor SYS_REFCURSOR;
BEGIN
    OPEN v_cursor FOR
        SELECT TITULO, SINOPSIS, DURACION, CLASIFICACION, FECHAESTRENO, URLTRAILER, URLPOSTER, ESTADO, IDIOMA
        FROM PELICULA_TB;
    RETURN v_cursor;
END FN_GETALL_PELICULA;

-- ============================================================
-- FUNCION 14: DISPONIBILIDAD DE FUNCION
-- ============================================================

CREATE OR REPLACE FUNCTION FN_GET_PELICULA_ID (p_id IN PELICULA_TB.ID_PELICULA%TYPE)
RETURN SYS_REFCURSOR AS
    v_cursor SYS_REFCURSOR;
BEGIN
    OPEN v_cursor FOR
        SELECT TITULO, SINOPSIS, DURACION, CLASIFICACION, FECHAESTRENO, URLTRAILER, URLPOSTER, ESTADO, IDIOMA
        FROM PELICULA_TB where ID_PELICULA=p_id;
    RETURN v_cursor;
END FN_GET_PELICULA_ID;

-- ============================================================
-- FUNCION 15: DISPONIBILIDAD DE FUNCION
-- ============================================================

CREATE OR REPLACE FUNCTION FN_GETALL_PELICULA_GENERO(sp_ID_GENERO IN number)
RETURN SYS_REFCURSOR AS
    v_cursor SYS_REFCURSOR;
BEGIN
    IF sp_ID_GENERO = 0 OR sp_ID_GENERO IS NULL THEN
    OPEN v_cursor FOR
        SELECT ID_PELICULA, TITULO, SINOPSIS, DURACION, CLASIFICACION, FECHAESTRENO, URLTRAILER, URLPOSTER, ESTADO, IDIOMA
        FROM PELICULA_TB;
    else
    OPEN v_cursor FOR
        SELECT distinct p.ID_PELICULA, p.TITULO, p.SINOPSIS, p.DURACION, p.CLASIFICACION, 
        p.FECHAESTRENO, p.URLTRAILER, p.URLPOSTER, p.ESTADO, p.IDIOMA
        FROM PELICULA_TB p INNER JOIN PELICULA_GENERO_TB pg 
        on p.ID_PELICULA = pg.ID_PELICULA where pg.ID_GENERO=sp_ID_GENERO;
    
    END IF;
    RETURN v_cursor;
END FN_GETALL_PELICULA_GENERO;


-- ============================================================
-- VERIFICACION DE FUNCIONES CREADAS
-- ============================================================

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'FUNCTION'
ORDER BY OBJECT_NAME;


-- ============================================================
-- CONTEO DE FUNCIONES INDEPENDIENTES VALIDAS
-- ============================================================

SELECT COUNT(*) AS TOTAL_FUNCIONES
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'FUNCTION'
AND STATUS = 'VALID';


-- ============================================================
-- VERIFICACION DE ERRORES DE COMPILACION
-- ============================================================

SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE TYPE = 'FUNCTION'
ORDER BY NAME, SEQUENCE;
