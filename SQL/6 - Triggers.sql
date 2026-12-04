-- ============================================================
-- TRIGGER 01: TRG_VALIDAR_PROMOCION_G8
-- Descripcion: Valida que el porcentaje de descuento este entre 0 y 100.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_PROMOCION_G8 
BEFORE INSERT OR UPDATE OF PORCENTAJEDESCUENTO
ON PROMOCION_TB
FOR EACH ROW
BEGIN
    IF :NEW.PORCENTAJEDESCUENTO < 0
       OR :NEW.PORCENTAJEDESCUENTO > 100 THEN

        RAISE_APPLICATION_ERROR(
            -20001,
            'El descuento debe estar entre 0 y 100'
        );

    END IF;
END;
/

ALTER TRIGGER TRG_VALIDAR_PROMOCION_G8 ENABLE;

-- ============================================================
-- TRIGGER 02: TRG_VALIDAR_SALA_BOLETO_G8
-- Descripcion: Verifica que el asiento pertenezca a la sala de la funcion.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_SALA_BOLETO_G8 
BEFORE INSERT OR UPDATE OF ID_FUNCION, ID_ASIENTO
ON BOLETO_TB
FOR EACH ROW
DECLARE
    V_SALA_FUNCION NUMBER;
    V_SALA_ASIENTO NUMBER;
BEGIN

    SELECT ID_SALA
    INTO V_SALA_FUNCION
    FROM FUNCION_TB
    WHERE ID_FUNCION = :NEW.ID_FUNCION;

    SELECT ID_SALA
    INTO V_SALA_ASIENTO
    FROM ASIENTO_TB
    WHERE ID_ASIENTO = :NEW.ID_ASIENTO;

    IF V_SALA_FUNCION <> V_SALA_ASIENTO THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'El asiento no pertenece a la sala de la funcion'
        );
    END IF;

END;
/

ALTER TRIGGER TRG_VALIDAR_SALA_BOLETO_G8 ENABLE;

-- ============================================================
-- TRIGGER 03: TRG_VALIDAR_CORREO_G8
-- Descripcion: Valida el formato del correo del cliente.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_CORREO_G8
BEFORE INSERT OR UPDATE OF CORREO ON CLIENTE_TB
FOR EACH ROW
BEGIN
    IF NOT REGEXP_LIKE(:NEW.CORREO,
        '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$') THEN
        RAISE_APPLICATION_ERROR(-20201, 'El formato del correo no es valido.');
    END IF;
END;
/

ALTER TRIGGER TRG_VALIDAR_CORREO_G8 ENABLE;

-- ============================================================
-- TRIGGER 04: TRG_VALIDAR_FUNCION_G8
-- Descripcion: Verifica que el horario cubra la duracion de la pelicula.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_FUNCION_G8
BEFORE INSERT OR UPDATE OF HORAINICIO, HORAFIN, ID_PELICULA ON FUNCION_TB
FOR EACH ROW
DECLARE
    V_DURACION NUMBER;
BEGIN
    SELECT DURACION INTO V_DURACION FROM PELICULA_TB
    WHERE ID_PELICULA = :NEW.ID_PELICULA;
    IF :NEW.HORAFIN < :NEW.HORAINICIO + NUMTODSINTERVAL(V_DURACION, 'MINUTE') THEN
        RAISE_APPLICATION_ERROR(-20202, 'El horario no cubre la duracion de la pelicula.');
    END IF;
END;
/

ALTER TRIGGER TRG_VALIDAR_FUNCION_G8 ENABLE;

-- ============================================================
-- TRIGGER 05: TRG_VALIDAR_ORDEN_G8
-- Descripcion: Valida la coherencia entre subtotal, descuento y total.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_ORDEN_G8
BEFORE INSERT OR UPDATE OF SUBTOTAL, DESCUENTO, TOTAL ON ORDEN_TB
FOR EACH ROW
BEGIN
    IF :NEW.DESCUENTO > :NEW.SUBTOTAL THEN
        RAISE_APPLICATION_ERROR(-20203, 'El descuento no puede superar el subtotal.');
    END IF;
    IF :NEW.TOTAL <> ROUND(:NEW.SUBTOTAL - :NEW.DESCUENTO, 2) THEN
        RAISE_APPLICATION_ERROR(-20204, 'El total de la orden es incorrecto.');
    END IF;
END;
/

ALTER TRIGGER TRG_VALIDAR_ORDEN_G8 ENABLE;

-- ============================================================
-- TRIGGER 06: TRG_VALIDAR_PAGO_G8
-- Descripcion: Impide que un pago activo individual supere el total de la orden.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_PAGO_G8
BEFORE INSERT OR UPDATE OF MONTO, ID_ORDEN, ESTADO ON PAGO_TB
FOR EACH ROW
DECLARE
    V_TOTAL NUMBER;
BEGIN
    IF :NEW.ESTADO = 1 THEN
        SELECT TOTAL INTO V_TOTAL FROM ORDEN_TB WHERE ID_ORDEN = :NEW.ID_ORDEN;
        IF :NEW.MONTO > V_TOTAL THEN
            RAISE_APPLICATION_ERROR(-20205, 'El pago supera el total de la orden.');
        END IF;
    END IF;
END;
/

ALTER TRIGGER TRG_VALIDAR_PAGO_G8 ENABLE;

-- ============================================================
-- TRIGGER 07: TRG_VALIDAR_ALIMENTO_G8
-- Descripcion: Impide registrar compras de alimentos no disponibles.
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_VALIDAR_ALIMENTO_G8
BEFORE INSERT OR UPDATE OF ID_ALIMENTO, CANTIDAD ON COMPRAALIMENTO_TB
FOR EACH ROW
DECLARE
    V_DISPONIBLE NUMBER;
BEGIN
    SELECT DISPONIBLE INTO V_DISPONIBLE FROM ALIMENTO_TB
    WHERE ID_ALIMENTO = :NEW.ID_ALIMENTO;
    IF V_DISPONIBLE = 0 THEN
        RAISE_APPLICATION_ERROR(-20206, 'El alimento seleccionado no esta disponible.');
    END IF;
END;
/

ALTER TRIGGER TRG_VALIDAR_ALIMENTO_G8 ENABLE;

-- VERIFICACION DE COMPILACION Y HABILITACION
SELECT o.OBJECT_NAME, o.STATUS AS COMPILACION, t.STATUS AS HABILITACION
FROM USER_OBJECTS o JOIN USER_TRIGGERS t ON t.TRIGGER_NAME = o.OBJECT_NAME
WHERE o.OBJECT_TYPE = 'TRIGGER' AND o.OBJECT_NAME IN (
    'TRG_VALIDAR_PROMOCION_G8',
    'TRG_VALIDAR_SALA_BOLETO_G8',
    'TRG_VALIDAR_CORREO_G8',
    'TRG_VALIDAR_FUNCION_G8',
    'TRG_VALIDAR_ORDEN_G8',
    'TRG_VALIDAR_PAGO_G8',
    'TRG_VALIDAR_ALIMENTO_G8'
) ORDER BY o.OBJECT_NAME;

SELECT NAME, LINE, POSITION, TEXT FROM USER_ERRORS
WHERE TYPE = 'TRIGGER' AND NAME IN (
    'TRG_VALIDAR_PROMOCION_G8',
    'TRG_VALIDAR_SALA_BOLETO_G8',
    'TRG_VALIDAR_CORREO_G8',
    'TRG_VALIDAR_FUNCION_G8',
    'TRG_VALIDAR_ORDEN_G8',
    'TRG_VALIDAR_PAGO_G8',
    'TRG_VALIDAR_ALIMENTO_G8'
) ORDER BY NAME, SEQUENCE;
