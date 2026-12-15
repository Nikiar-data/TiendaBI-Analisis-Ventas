# ¿Por qué cayeron las ventas? Análisis de ventas con SQL Server

Proyecto de análisis de datos sobre una tienda que en 2025 vendió **43 % menos** que en 2024. Con T-SQL busqué la causa, bajando del resultado general al detalle (año → mes → producto → cliente → vendedor), y automaticé el reporte mensual.

> **Nota:** la base de datos `TiendaBI` es un conjunto de **datos simulados de práctica**. Los nombres de clientes, productos y vendedores son ficticios.

---

## La historia en un párrafo

En 2025 la tienda vendió **S/ 182,925**, un **43 % menos** que en 2024 (S/ 322,692). No fue por precios ni por rentabilidad: el ticket promedio (~S/ 3,160) y el % de margen (~28 %) se mantuvieron. Tampoco fue culpa de un producto o de un vendedor: todos cayeron. La causa es que **los mismos 32 clientes compraron menos veces** (de 3.2 a 1.8 compras al año), y **18 de ellos llevan más de 3 meses sin volver**.

**Recomendación:** reactivar a los clientes actuales, empezando por los 16 que están en riesgo, en lugar de invertir en captar clientes nuevos.

| | Clientes | × Frecuencia | × Ticket promedio | = Ventas |
|---|---|---|---|---|
| 2024 | 32 | 3.19 | S/ 3,163.64 | S/ 322,691.70 |
| 2025 | 32 | 1.81 | S/ 3,153.88 | S/ 182,925.10 |
| Cambio | Igual | **−43 %** | −0.31 % | **−43 %** |

---

## Preguntas de negocio y hallazgos

| Misión | Pregunta | Hallazgo |
|---|---|---|
| 1. KPIs | ¿Cómo está el negocio? | S/ 505,617 en ventas y 28 % de margen bruto: de cada 100 soles vendidos, 72 pagan la mercadería y quedan 28. |
| 2. Años | ¿Crecimos o caímos? | Las ventas cayeron 43 % por 43 % menos órdenes. Ticket y % de margen se mantuvieron. |
| 3. Meses | ¿La caída fue pareja? | No: marzo cayó 75 %, mientras que febrero (+3 %) y diciembre (+28 %) crecieron. |
| 4. Productos | ¿Qué productos explican la caída? | Cayeron los 18. Cuatro productos hacen el 66 % de las ventas y explican el 67 % de la caída. Los más vendidos dejan menos % de margen (22–27 %) que los accesorios (hasta 48 %). |
| 5. Clientes | ¿Perdimos clientes o compran menos? | Los 32 clientes siguen comprando, pero con menos frecuencia. El 56 % lleva más de 90 días sin comprar. |
| 6. Vendedores | ¿Algún vendedor explica la caída? | No: cayeron los cuatro (−34 % a −50 %). Ana genera el 41 % de las ventas con el mismo número de órdenes, gracias a un ticket que duplica al del resto. |
| 7. Automatización | ¿Cómo mantener el reporte al día? | Tabla resumen mensual, procedimiento almacenado y un Job del Agente SQL Server que la recalcula cada mes. |

## Recomendaciones

1. **Reactivar clientes:** campaña para los 16 clientes en riesgo (91–180 días sin comprar) y contacto personal a los 2 inactivos.
2. **Subir el ticket del equipo:** que Ana comparta cómo vende y ofrecer accesorios de margen alto junto con los productos grandes.
3. **Reducir la dependencia:** una sola vendedora concentra el 41 % de las ventas y 4 productos concentran el 66 %.
4. **Revisar el catálogo de Libros:** 2 de sus 3 productos nunca se vendieron.

---

## Técnicas de SQL utilizadas

- Vista de negocio con `JOIN` de 6 tablas y filtro de órdenes válidas
- Agregaciones con `GROUP BY`, `COUNT(DISTINCT)` y control de granularidad
- CTE (`WITH`), incluso encadenados
- Funciones de ventana: `LAG`, `SUM() OVER()`, `RANK`, `DENSE_RANK`, `PARTITION BY`
- Pivoteo con `SUM(CASE ...)` y `COUNT(DISTINCT CASE ...)`
- Anti-join (`LEFT JOIN` + `IS NULL`)
- Segmentación con `CASE`, `DATEDIFF` y variables (`DECLARE`)
- Función escalar reutilizable con `NULLIF` (variación %)
- Tabla resumen, procedimiento almacenado con transacción y Job del Agente SQL Server

## Estructura del repositorio

| Archivo | Contenido |
|---|---|
| `01_Carga_TiendaBI.sql` | Crea la base de datos `TiendaBI`, sus tablas y carga los datos de práctica |
| `02_Analisis_TiendaBI.sql` | Todo el análisis, misión por misión, con su conclusión |

## Cómo reproducirlo

1. Abrir SQL Server Management Studio (SQL Server 2019 o superior).
2. Ejecutar `01_Carga_TiendaBI.sql` una sola vez.
3. Ejecutar `02_Analisis_TiendaBI.sql` por bloques (cada misión está separada con `GO`).

---

**Herramientas:** SQL Server 2025 · T-SQL · SQL Server Management Studio · Agente SQL Server

**Autor:** Nikiar Alonso Auccasi Calderón · Ingeniería de Sistemas e Informática (UTP)
