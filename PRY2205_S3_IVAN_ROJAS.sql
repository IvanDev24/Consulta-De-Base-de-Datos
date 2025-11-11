-- ==========================
-- CASO 1: Clientes por rango de renta
-- Reglas: usar &RENTA_MINIMA y &RENTA_MAXIMA; solo con celular; RUT formateado; tramos; orden por nombre.
-- Tablas: CLIENTE(NUMRUT_CLI, DVRUT_CLI, NOMBRE_CLI, APPATERNO_CLI, APMATERNO_CLI, CELULAR_CLI, RENTA_CLI)
-- ==========================
SELECT
  REPLACE(TRIM(TO_CHAR(c.NUMRUT_CLI, 'FM999G999G999G999')), ',', '.') || '-' || c.DVRUT_CLI AS RUT,
  INITCAP(TRIM(c.NOMBRE_CLI || ' ' || c.APPATERNO_CLI || ' ' || c.APMATERNO_CLI))          AS CLIENTE,
  TO_CHAR(ROUND(NVL(c.RENTA_CLI,0)), 'FM$999G999G999G990')                                  AS RENTA,
  TO_CHAR(c.CELULAR_CLI)                                                                    AS CELULAR,
  CASE
    WHEN NVL(c.RENTA_CLI,0) > 500000 THEN 'TRAMO 1'
    WHEN NVL(c.RENTA_CLI,0) BETWEEN 400000 AND 500000 THEN 'TRAMO 2'
    WHEN NVL(c.RENTA_CLI,0) BETWEEN 200000 AND 399999 THEN 'TRAMO 3'
    ELSE 'TRAMO 4'
  END                                                                                       AS TRAMO
FROM CLIENTE c
WHERE NVL(c.RENTA_CLI,0) BETWEEN TO_NUMBER(&RENTA_MINIMA) AND TO_NUMBER(&RENTA_MAXIMA)
  AND c.CELULAR_CLI IS NOT NULL
  AND c.CELULAR_CLI > 0
ORDER BY CLIENTE ASC;

-- ==========================
-- CASO 2: Promedio de sueldo por categoría y sucursal
-- Regla: filtrar por sueldo promedio mínimo (&PROM_MIN)
-- Tablas: EMPLEADO(SUELDO_EMP, ID_CATEGORIA_EMP, ID_SUCURSAL), CATEGORIA_EMPLEADO(...), SUCURSAL(...)
-- ==========================
SELECT
  s.DESC_SUCURSAL                                       AS SUCURSAL,
  ce.DESC_CATEGORIA_EMP                                 AS CATEGORIA,
  TO_CHAR(ROUND(AVG(NVL(e.SUELDO_EMP,0))), 'FM$999G999G999G990') AS PROMEDIO_SUELDO
FROM EMPLEADO e
JOIN SUCURSAL s           ON s.ID_SUCURSAL = e.ID_SUCURSAL
JOIN CATEGORIA_EMPLEADO ce ON ce.ID_CATEGORIA_EMP = e.ID_CATEGORIA_EMP
GROUP BY s.DESC_SUCURSAL, ce.DESC_CATEGORIA_EMP
HAVING AVG(NVL(e.SUELDO_EMP,0)) >= TO_NUMBER(&PROM_MIN)
ORDER BY SUCURSAL, CATEGORIA;

-- ==========================
-- CASO 3: Arriendo promedio por tipo de propiedad (SIN WITH)
-- Reglas: mapear A–E; total propiedades; prom. arriendo; prom. superficie; prom. $/m2;
--         segmentación; filtrar $/m2 > 1000; ordenar por $/m2 desc.
-- Tablas: TIPO_PROPIEDAD(ID_TIPO_PROPIEDAD), PROPIEDAD(...), ARRIENDO_PROPIEDAD(...)
-- ==========================
SELECT
  CASE tp.ID_TIPO_PROPIEDAD
    WHEN 'A' THEN 'CASA'
    WHEN 'B' THEN 'DEPARTAMENTO'
    WHEN 'C' THEN 'LOCAL'
    WHEN 'D' THEN 'PARCELA SIN CASA'
    WHEN 'E' THEN 'PARCELA CON CASA'
    ELSE 'OTRO'
  END                                                         AS "TIPO DE PROPIEDAD",
  COUNT(DISTINCT p.NRO_PROPIEDAD)                             AS "TOTAL PROPIEDADES",
  TO_CHAR(ROUND(AVG(NVL(p.VALOR_ARRIENDO,0))), 'FM$999G999G999G990') AS "PROM. ARRIENDO",
  ROUND(AVG(NVL(p.SUPERFICIE,0)))                             AS "PROM. SUPERFICIE (M2)",
  TO_CHAR(ROUND(AVG(
      CASE WHEN NVL(p.SUPERFICIE,0) > 0
           THEN NVL(p.VALOR_ARRIENDO,0) / p.SUPERFICIE
           ELSE 0 END)), 'FM$999G999G999G990')                AS "PROM. $/M2",
  CASE
    WHEN AVG(CASE WHEN NVL(p.SUPERFICIE,0) > 0 THEN NVL(p.VALOR_ARRIENDO,0) / p.SUPERFICIE ELSE 0 END) < 5000
      THEN 'Económico'
    WHEN AVG(CASE WHEN NVL(p.SUPERFICIE,0) > 0 THEN NVL(p.VALOR_ARRIENDO,0) / p.SUPERFICIE ELSE 0 END) BETWEEN 5000 AND 10000
      THEN 'Medio'
    ELSE 'Alto'
  END                                                         AS "SEGMENTO"
FROM PROPIEDAD p
JOIN TIPO_PROPIEDAD tp  ON tp.ID_TIPO_PROPIEDAD = p.ID_TIPO_PROPIEDAD
JOIN ARRIENDO_PROPIEDAD ap ON ap.NRO_PROPIEDAD = p.NRO_PROPIEDAD
GROUP BY tp.ID_TIPO_PROPIEDAD
HAVING AVG(CASE WHEN NVL(p.SUPERFICIE,0) > 0 THEN NVL(p.VALOR_ARRIENDO,0) / p.SUPERFICIE ELSE 0 END) > 1000
ORDER BY AVG(CASE WHEN NVL(p.SUPERFICIE,0) > 0 THEN NVL(p.VALOR_ARRIENDO,0) / p.SUPERFICIE ELSE 0 END) DESC;
