/*=====================================================================================
  PROYECTO TIENDABI: ¿POR QUÉ CAYERON LAS VENTAS EN 2025?
  Autor: Nikiar Alonso Auccasi Calderón
  Motor: SQL Server 2025 (T-SQL)
  Datos: base de práctica con datos simulados de una tienda (2024–2025).

  HISTORIA COMPLETA:
  En 2025 la tienda vendió S/ 182,925, un 43 % menos que en 2024 (S/ 322,692).
  No fue por precios ni por rentabilidad: el ticket promedio (~S/ 3,160) y el
  % de margen (~28 %) se mantuvieron. Tampoco fue culpa de un producto o de un
  vendedor: todos cayeron. La causa es que los mismos 32 clientes compraron menos
  veces (de 3.2 compras al año pasaron a 1.8), y 18 de ellos llevan más de 3 meses
  sin volver.
  Recomendación: reactivar a los clientes, empezando por los que están
  en riesgo.

=====================================================================================*/

USE TiendaBI;
GO

/*-------------------------------------------------------------------------------------
  EXPLORACIÓN INICIAL: revisar qué contiene cada tabla
-------------------------------------------------------------------------------------*/
SELECT * FROM Clientes;
SELECT * FROM Ordenes;
SELECT * FROM DetalleOrdenes;
SELECT * FROM Departamentos;
SELECT * FROM Productos;
SELECT * FROM Categorias;
SELECT * FROM Empleados;
GO


/*=====================================================================================
  MISIÓN 0: PREPARAR LOS DATOS
=====================================================================================*/

-- Todo el análisis BI va en este esquema (solo se crea si no existe)
IF SCHEMA_ID('analisis') IS NULL
    EXEC('CREATE SCHEMA analisis');
GO

/* Vista de ventas: solo incluye órdenes completadas y enviadas. Las canceladas no son
   ventas y las pendientes aún pueden cancelarse. Así, las órdenes pasan de 200
   registradas a 160 ventas reales. */
CREATE OR ALTER VIEW analisis.Vi_Ventas
AS
SELECT o.OrdenID, o.FechaOrden, YEAR(o.FechaOrden) AS [Año_Orden], MONTH(o.FechaOrden) AS [Mes_Orden],
CASE MONTH(o.FechaOrden)
	WHEN 1 THEN 'Enero'
	WHEN 2 THEN 'Febrero'
	WHEN 3 THEN 'Marzo'
	WHEN 4 THEN 'Abril'
	WHEN 5 THEN 'Mayo'
	WHEN 6 THEN 'Junio'
	WHEN 7 THEN 'Julio'
	WHEN 8 THEN 'Agosto'
	WHEN 9 THEN 'Septiembre'
	WHEN 10 THEN 'Octubre'
	WHEN 11 THEN 'Noviembre'
	WHEN 12 THEN 'Diciembre'
	END AS Mes_Orden_Text,
c.ClienteID, (c.Nombre + ' ' + c.Apellido) AS [Nombre_Cliente], c.Pais, c.Segmento,
e.EmpleadoID, e.Nombre AS [Nombre_Empleado],
p.ProductoID, p.Nombre AS [Producto_Nombre], ca.Nombre AS [Categoria_Nombre],
d.Cantidad,
(d.Cantidad * d.PrecioUnitario * (1 - d.Descuento)) AS [Venta_total],
(d.Cantidad * p.Costo) AS [Costo],
((d.Cantidad * d.PrecioUnitario * (1 - d.Descuento)) - (d.Cantidad * p.Costo)) AS [Margen]
FROM DetalleOrdenes d
JOIN Ordenes o     ON o.OrdenID = d.OrdenID
JOIN Productos p   ON p.ProductoID = d.ProductoID
JOIN Clientes c    ON c.ClienteID = o.ClienteID
JOIN Categorias ca ON ca.CategoriaID = p.CategoriaID
JOIN Empleados e   ON e.EmpleadoID = o.EmpleadoID
WHERE o.Estado IN ('Completada', 'Enviada');
GO

SELECT * FROM analisis.Vi_Ventas;
GO
/* Función de apoyo: calcula la variación % en un solo lugar.
   NULLIF evita el error de división entre cero (si el valor anterior es 0, devuelve NULL).
   Va aquí, antes de usarla en las misiones. */
CREATE OR ALTER FUNCTION analisis.fn_Variacion (@Nuevo DECIMAL(18,2), @Anterior DECIMAL(18,2))
RETURNS DECIMAL(10,2)
AS
BEGIN
    RETURN 100.0 * (@Nuevo - @Anterior) / NULLIF(@Anterior, 0);
END;
GO
/*=====================================================================================
  MISIÓN 1: KPIs DEL NEGOCIO
=====================================================================================*/
SELECT SUM(Venta_total) AS [Venta_total_generada],
       COUNT(DISTINCT OrdenID) AS [N_de_ordenes],
       SUM(Cantidad) AS [Unidades_vendidas],
       SUM(Venta_total) / COUNT(DISTINCT OrdenID) AS [Ticket_promedio],
       SUM(Margen) AS [Margen_total],
       SUM(Margen) / SUM(Venta_total) * 100 AS [%_Margen_bruto],
       SUM(Costo) AS [Costos],
       SUM(Costo) / SUM(Venta_total) * 100 AS [%_Costo],
       COUNT(DISTINCT ClienteID) AS [Clientes_Distintos]
FROM analisis.Vi_Ventas;
GO
/* STORYTELLING:
   La tienda vendió S/ 505,616.80 a 32 clientes. De esos ingresos, S/ 363,157 (72 %) se
   fueron en pagar la mercadería y quedaron S/ 142,459.80 (28 %) de margen bruto.
   Dicho simple: de cada 100 soles que vendemos, 72 pagan los productos y nos quedan 28
   para cubrir sueldos, alquiler y ganar. Cada orden deja en promedio S/ 3,160. */


/*=====================================================================================
  MISIÓN 2: 2024 CONTRA 2025
=====================================================================================*/
WITH variacion AS (
	SELECT Año_Orden, SUM(Venta_total) AS [Ventas],
	       SUM(Margen) / SUM(Venta_total) * 100 AS [%_Margen],
	       COUNT(DISTINCT OrdenID) AS [N_ordenes],
	       SUM(Venta_total) / COUNT(DISTINCT OrdenID) AS [Ticket_Promedio]
	FROM analisis.Vi_Ventas
	GROUP BY Año_Orden)
SELECT Año_Orden, Ventas,
       LAG(Ventas) OVER (ORDER BY Año_Orden) AS Venta_Anterior,
       [%_Margen],
       ROUND((Ventas - LAG(Ventas) OVER (ORDER BY Año_Orden)) / LAG(Ventas) OVER (ORDER BY Año_Orden) * 100, 2) AS [Var_%_Ventas],
       N_ordenes,
       LAG(N_ordenes) OVER (ORDER BY Año_Orden) AS Orden_anterior,
       ROUND(100.0 * (N_ordenes - LAG(N_ordenes) OVER (ORDER BY Año_Orden)) / LAG(N_ordenes) OVER (ORDER BY Año_Orden), 2) AS [Var_%_Ordenes],
       Ticket_Promedio
FROM variacion;
GO
/* STORYTELLING:
   En 2025 vendimos S/ 182,925, un 43 % menos que en 2024 (S/ 322,692). La caída no se
   debe al precio ni a la rentabilidad: el ticket promedio (~S/ 3,160) y el % de margen
   (~28 %) se mantuvieron. La causa es que recibimos 43 % menos órdenes (58 frente a 102).
   Es un problema de volumen: cada venta sigue siendo igual de buena, pero vendemos
   menos veces. Siguiente paso: averiguar por qué bajaron las órdenes. */


/*=====================================================================================
  MISIÓN 3: MES POR MES (cada mes contra el mismo mes del año anterior)
=====================================================================================*/
WITH comparacion_ventas_año AS (
	SELECT Mes_Orden, Mes_Orden_Text AS Mes,
	       SUM(CASE WHEN Año_Orden = 2024 THEN Venta_total END) AS Ventas_2024,
	       SUM(CASE WHEN Año_Orden = 2025 THEN Venta_total END) AS Ventas_2025
	FROM analisis.Vi_Ventas
	GROUP BY Mes_Orden_Text, Mes_Orden)
SELECT Mes, Ventas_2024, Ventas_2025,
       ((Ventas_2025 - Ventas_2024) / Ventas_2024) * 100 AS [Var_%]
FROM comparacion_ventas_año
ORDER BY Mes_Orden;
GO
/* STORYTELLING:
   La caída de 2025 no fue pareja: marzo (−75 %), enero, agosto y junio cayeron más de
   50 %, mientras que febrero y diciembre crecieron. En casi todos los meses bajaron las
   órdenes, pero en algunos también influyó el tamaño de la compra. Siguiente paso:
   revisar qué productos y qué clientes explican los meses más golpeados. */


/*=====================================================================================
  MISIÓN 4: PRODUCTOS
=====================================================================================*/

-- PARTE A: ranking de productos, participación en ventas y aporte al margen
WITH Resumen AS (
	SELECT Producto_Nombre AS [Nombre], SUM(Venta_total) AS [Ventas],
	       SUM(Cantidad) AS [Cantidades], SUM(Margen) AS [Margen_Total],
	       (SUM(Margen) / SUM(Venta_total)) * 100 AS [%_margen]
	FROM analisis.Vi_Ventas
	GROUP BY Producto_Nombre)
SELECT Nombre, Ventas, Cantidades, Margen_Total, [%_margen],
       (Ventas / SUM(Ventas) OVER()) * 100 AS [%_participacion_ventas],
       (Margen_Total / SUM(Margen_Total) OVER()) * 100 AS [%_aporte_margen]
FROM Resumen
ORDER BY Ventas DESC;
GO
/* STORYTELLING:
   Cuatro de nuestros 18 productos vendidos (Smartphone, Impresora Láser, Silla Ergonómica
   y Laptop 14") generan el 66 % de las ventas. Son los que más venden, pero los que menos
   % de margen dejan (22–27 %); los accesorios dejan hasta 48 %, aunque en soles aportan
   poco: el Smartphone, con 25.5 % de margen, deja S/ 34,360; el Mouse, con 48 %, solo
   S/ 3,580. Recomendación: vender los accesorios de margen alto junto con los productos
   grandes (un mouse o audífonos con cada laptop o smartphone). */

-- PARTE B: ¿qué productos cayeron en 2025 y cuánto pesa cada uno en la caída?
WITH Resumen AS (
	SELECT Producto_Nombre AS Nombre,
	       SUM(CASE WHEN Año_Orden = 2025 THEN Venta_total END) AS Venta_2025,
	       SUM(CASE WHEN Año_Orden = 2024 THEN Venta_total END) AS Venta_2024
	FROM analisis.Vi_Ventas
	GROUP BY Producto_Nombre)
SELECT Nombre, Venta_2025, Venta_2024,
       (Venta_2025 - Venta_2024) AS [Diferencia],
       analisis.fn_Variacion(Venta_2025, Venta_2024) AS [Var_%],
       ((Venta_2025 - Venta_2024) / SUM(Venta_2025 - Venta_2024) OVER()) * 100 AS [%_Perdida_General]
FROM Resumen
ORDER BY Diferencia;
GO
/* STORYTELLING:
   La caída de 2025 fue generalizada: los 18 productos vendieron menos, así que no es
   problema de un producto puntual. Los 4 productos estrella explican el 67 % de los
   soles que se dejaron de vender, porque son los que más pesan; solo el Smartphone
   explica el 32 %. Como todo cayó a la vez, la sospecha pasa a los clientes. */

-- PARTE C1: productos que nunca se vendieron (anti-join)
SELECT p.ProductoID, p.Nombre
FROM Productos p
LEFT JOIN analisis.Vi_Ventas av ON p.ProductoID = av.ProductoID
WHERE av.OrdenID IS NULL;
GO
/* STORYTELLING:
   De los 20 productos del catálogo, 2 nunca se vendieron: Novela y Enciclopedia, ambos de
   Libros. En esa categoría solo se vendió el Libro de SQL (S/ 2,640): es la más débil. */

-- PARTE C2: el top 2 de cada categoría
WITH Ventas_cat_pro AS (
	SELECT Categoria_Nombre AS Categoria, Producto_Nombre AS Producto, SUM(Venta_total) AS Venta
	FROM analisis.Vi_Ventas
	GROUP BY Producto_Nombre, Categoria_Nombre),
Ranking AS (
	SELECT Categoria, Producto, Venta,
	       DENSE_RANK() OVER (PARTITION BY Categoria ORDER BY Venta DESC) AS [Posicion]
	FROM Ventas_cat_pro)
SELECT Categoria, Producto, Venta, [Posicion]
FROM Ranking
WHERE [Posicion] <= 2
ORDER BY Categoria, [Posicion];
GO
/* STORYTELLING:
   Los productos estrella de cada categoría son: Deportes (Bicicleta, Mancuernas),
   Electrónica (Smartphone, Laptop 14"), Hogar (Aspiradora, Cafetera), Oficina (Impresora
   Láser, Silla Ergonómica) y Libros (solo el Libro de SQL, porque no vendió otro). */


/*=====================================================================================
  MISIÓN 5: CLIENTES
  Pregunta del gerente: "¿Perdimos clientes, o los mismos clientes nos compran menos veces?"
=====================================================================================*/

-- PARTE A: clientes y frecuencia de compra por año
SELECT Año_Orden,
       COUNT(DISTINCT OrdenID) AS [N_Ordenes],
       COUNT(DISTINCT ClienteID) AS [N_Clientes],
       1.0 * COUNT(DISTINCT OrdenID) / COUNT(DISTINCT ClienteID) AS [Frecuencia]
FROM analisis.Vi_Ventas
GROUP BY Año_Orden;
GO
/* STORYTELLING:
   Compraron 32 clientes en cada año, pero la frecuencia cayó: en 2024 cada cliente compró
   en promedio 3.2 veces; en 2025, solo 1.8. Falta confirmar si son los mismos 32 clientes. */

-- PARTE B: ¿son los mismos clientes? (retenidos, perdidos y nuevos)
WITH Por_Cliente AS (
	SELECT ClienteID,
	       COUNT(DISTINCT CASE WHEN Año_Orden = 2024 THEN OrdenID END) AS Ordenes_2024,
	       COUNT(DISTINCT CASE WHEN Año_Orden = 2025 THEN OrdenID END) AS Ordenes_2025
	FROM analisis.Vi_Ventas
	GROUP BY ClienteID),
Clasificado AS (
	SELECT ClienteID,
	       CASE
	           WHEN Ordenes_2024 > 0 AND Ordenes_2025 > 0 THEN 'Retenido'
	           WHEN Ordenes_2024 > 0 THEN 'Perdido'
	           WHEN Ordenes_2025 > 0 THEN 'Nuevo'
	       END AS Estado
	FROM Por_Cliente)
SELECT Estado, COUNT(*) AS N_Clientes
FROM Clasificado
GROUP BY Estado;
GO
/* STORYTELLING:
   No perdimos clientes: los 32 compraron en 2024 y en 2025, y no llegó ninguno nuevo.
   Lo que cayó fue la frecuencia (de 3.2 a 1.8 compras al año), y eso explica toda la
   caída de órdenes. La buena noticia es que los clientes siguen ahí: no hay que salir a
   buscar nuevos, sino reactivar a los que ya tenemos. El porqué compran menos no está en
   los datos; es una hipótesis por investigar. */

-- PARTE C: recencia (días sin comprar a la fecha de corte) y segmentación
DECLARE @FechaCorte DATE = '2025-12-31';
WITH tiempo_ausencia AS (
	SELECT ClienteID, Nombre_Cliente AS Cliente,
	       MAX(FechaOrden) AS ultima_fecha,
	       DATEDIFF(DAY, MAX(FechaOrden), @FechaCorte) AS Dias_ausencia
	FROM analisis.Vi_Ventas
	GROUP BY ClienteID, Nombre_Cliente),
Segmen_Estado AS (
	SELECT Cliente, ultima_fecha, Dias_ausencia,
	       CASE
	           WHEN Dias_ausencia <= 90 THEN 'Activo'
	           WHEN Dias_ausencia BETWEEN 91 AND 180 THEN 'En riesgo'
	           ELSE 'Inactivo'
	       END AS Estado
	FROM tiempo_ausencia)
SELECT Estado, COUNT(Cliente) AS N_Clientes
FROM Segmen_Estado
GROUP BY Estado;
GO
/* STORYTELLING:
   Al cierre de 2025, 18 de 32 clientes (56 %) llevan más de 3 meses sin comprar: 16 en
   riesgo y 2 inactivos (Rosa Pérez, 200 días; Juan Pérez, 195). Más de la mitad de la
   cartera se está enfriando. Recomendación: contactar primero a los 16 en riesgo, antes de
   que pasen a inactivos, y llamar personalmente a los 2 inactivos. */


/*=====================================================================================
  MISIÓN 6: VENDEDORES
=====================================================================================*/

-- PARTE A: ranking de vendedores
WITH Resumen_1 AS (
	SELECT EmpleadoID, Nombre_Empleado, SUM(Venta_total) AS Ventas,
	       COUNT(DISTINCT OrdenID) AS N_ordenes,
	       SUM(Venta_total) / COUNT(DISTINCT OrdenID) AS Ticket_promedio
	FROM analisis.Vi_Ventas
	GROUP BY EmpleadoID, Nombre_Empleado),
Resumen_2 AS (
	SELECT Nombre_Empleado, Ventas, N_ordenes, Ticket_promedio,
	       (Ventas / SUM(Ventas) OVER() * 100) AS [%_participacion]
	FROM Resumen_1)
SELECT Nombre_Empleado, Ventas, N_ordenes, Ticket_promedio, [%_participacion],
       RANK() OVER (ORDER BY Ventas DESC) AS [Ranking]
FROM Resumen_2;
GO
/* STORYTELLING:
   Los cuatro vendedores atendieron 40 órdenes cada uno, pero Ana vendió casi el triple que
   Diego porque sus clientes gastan más por orden (S/ 5,173 frente a ~S/ 2,500 del resto).
   Ana genera el 41 % de las ventas: es muy valiosa, pero la tienda depende mucho de ella. */

-- PARTE B: ¿quién cayó más de 2024 a 2025?
WITH Empleado_resumen AS (
	SELECT Nombre_Empleado,
	       SUM(CASE WHEN Año_Orden = 2025 THEN Venta_total END) AS Venta_2025,
	       SUM(CASE WHEN Año_Orden = 2024 THEN Venta_total END) AS Venta_2024
	FROM analisis.Vi_Ventas
	GROUP BY EmpleadoID, Nombre_Empleado)
SELECT Nombre_Empleado, Venta_2025, Venta_2024,
       analisis.fn_Variacion(Venta_2025, Venta_2024) AS [%_variacion]
FROM Empleado_resumen
ORDER BY [%_variacion] DESC;
GO
/* STORYTELLING:
   La caída afectó a los 4 vendedores (−34 % a −50 %), así que no es un problema individual:
   los clientes compran menos veces y eso afecta a todos. Ana cayó menos y tiene el ticket
   más alto. Recomendación: que Ana comparta cómo vende (por ejemplo, ofreciendo productos
   complementarios), capacitar al equipo para subir su ticket y reducir la dependencia de
   Ana, que genera el 41 % de las ventas. */


/*=====================================================================================
  MISIÓN 7: AUTOMATIZAR EL REPORTE MENSUAL
=====================================================================================*/

-- Tabla resumen: una fila por año y mes, con los indicadores ya calculados
DROP TABLE IF EXISTS analisis.Resumen_Mensual;
GO
CREATE TABLE analisis.Resumen_Mensual (
	año INT NOT NULL,
	mes INT NOT NULL,
	ventas DECIMAL(20,2) NOT NULL,
	ordenes INT NOT NULL,
	ticket DECIMAL(20,2),
	margen DECIMAL(20,2),
	[%_margen] DECIMAL(10,2),
	fecha_actualizacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
	PRIMARY KEY (año, mes)
);
GO

-- Procedimiento: vacía la tabla y la vuelve a llenar con los datos más recientes
CREATE OR ALTER PROC analisis.usp_Actualizar_Resumen_Mensual
AS
BEGIN
	BEGIN TRANSACTION;
		TRUNCATE TABLE analisis.Resumen_Mensual;

		INSERT INTO analisis.Resumen_Mensual (año, mes, ventas, ordenes, ticket, margen, [%_margen])
		SELECT Año_Orden, Mes_Orden,
		       SUM(Venta_total) AS Ventas,
		       COUNT(DISTINCT OrdenID) AS N_Ordenes,
		       SUM(Venta_total) / COUNT(DISTINCT OrdenID) AS Ticket,
		       SUM(Margen) AS Margen,
		       SUM(Margen) / SUM(Venta_total) * 100 AS [%_Margen]
		FROM analisis.Vi_Ventas
		GROUP BY Año_Orden, Mes_Orden;
	COMMIT;
END;
GO

-- Prueba del procedimiento: deben salir 24 filas (12 meses × 2 años)
EXEC analisis.usp_Actualizar_Resumen_Mensual;
SELECT * FROM analisis.Resumen_Mensual ORDER BY año, mes;
GO

/* JOB DEL AGENTE SQL SERVER: "Actualizar Resumen Mensual" (creado desde SSMS)
   Paso: EXEC analisis.usp_Actualizar_Resumen_Mensual;  (base de datos: TiendaBI)
   Programación: mensual, día 1, 6:00 a. m.

   STORYTELLING:
   Este Job convierte el reporte en uno que se actualiza solo. El primer día de cada mes
   calcula las ventas, las órdenes, el ticket y el margen de cada mes, y los deja listos:
   el gerente abre el reporte y siempre ve los números al día, sin esperar a que alguien
   los prepare. En este proyecto es una prueba de concepto, porque los datos no cambian;
   con un sistema de ventas que registre órdenes nuevas cada día, el Job ahorraría el
   trabajo de armar el reporte a mano cada mes. */
