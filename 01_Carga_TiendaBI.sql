/* =====================================================================
   TiendaBI - SCRIPT DE CREACIÓN Y CARGA (ejecutar UNA sola vez)
   ---------------------------------------------------------------------
   Este archivo crea las tablas y las llena con datos.
   NO escribas consultas de práctica aquí. Para eso usa
   TiendaBI_practicas.sql.

   Protección: si las tablas ya existen, el script se detiene y no
   ejecuta nada (así no se vuelven a duplicar los datos).
   ===================================================================== */

IF DB_ID('TiendaBI') IS NULL
    CREATE DATABASE TiendaBI;
GO
USE TiendaBI;
GO

IF OBJECT_ID('dbo.DetalleOrdenes', 'U') IS NOT NULL
BEGIN
    RAISERROR('TiendaBI ya tiene las tablas creadas. Este script es solo para crear la base desde cero. No se ejecutó nada.', 16, 1);
    SET NOEXEC ON;   -- a partir de aquí SSMS no ejecuta nada más
END
GO

CREATE TABLE Categorias (
    CategoriaID INT PRIMARY KEY,
    Nombre      NVARCHAR(50) NOT NULL
);

CREATE TABLE Productos (
    ProductoID  INT PRIMARY KEY,
    Nombre      NVARCHAR(80) NOT NULL,
    CategoriaID INT NOT NULL REFERENCES Categorias(CategoriaID),
    PrecioLista DECIMAL(10,2) NOT NULL,
    Costo       DECIMAL(10,2) NOT NULL,
    Stock       INT NOT NULL
);

CREATE TABLE Departamentos (
    DepartamentoID INT PRIMARY KEY,
    Nombre         NVARCHAR(50) NOT NULL
);

CREATE TABLE Empleados (
    EmpleadoID        INT PRIMARY KEY,
    Nombre            NVARCHAR(50) NOT NULL,
    Apellido          NVARCHAR(50) NOT NULL,
    DepartamentoID    INT NOT NULL REFERENCES Departamentos(DepartamentoID),
    JefeID            INT NULL REFERENCES Empleados(EmpleadoID),
    FechaContratacion DATE NOT NULL,
    Salario           DECIMAL(10,2) NOT NULL
);

CREATE TABLE Clientes (
    ClienteID     INT PRIMARY KEY,
    Nombre        NVARCHAR(60) NOT NULL,
    Apellido      NVARCHAR(60) NOT NULL,
    Ciudad        NVARCHAR(50) NOT NULL,
    Pais          NVARCHAR(40) NOT NULL,
    Segmento      NVARCHAR(30) NOT NULL,
    FechaRegistro DATE NOT NULL
);

CREATE TABLE Ordenes (
    OrdenID    INT PRIMARY KEY,
    ClienteID  INT NOT NULL REFERENCES Clientes(ClienteID),
    EmpleadoID INT NOT NULL REFERENCES Empleados(EmpleadoID),
    FechaOrden DATE NOT NULL,
    Estado     NVARCHAR(20) NOT NULL,
    MetodoPago NVARCHAR(20) NOT NULL
);

CREATE TABLE DetalleOrdenes (
    DetalleID      INT IDENTITY(1,1) PRIMARY KEY,
    OrdenID        INT NOT NULL REFERENCES Ordenes(OrdenID),
    ProductoID     INT NOT NULL REFERENCES Productos(ProductoID),
    Cantidad       INT NOT NULL,
    PrecioUnitario DECIMAL(10,2) NOT NULL,
    Descuento      DECIMAL(4,2) NOT NULL,
    CONSTRAINT UQ_DetalleOrdenes_Orden_Producto UNIQUE (OrdenID, ProductoID)  -- evita líneas duplicadas
);
GO

/* ============ DATOS FIJOS ============ */
INSERT INTO Categorias VALUES
(1,N'Electrónica'),(2,N'Hogar'),(3,N'Deportes'),(4,N'Oficina'),(5,N'Libros');

INSERT INTO Productos VALUES
(1 ,N'Laptop 14"',          1,2500,1900,35),
(2 ,N'Smartphone',          1,1800,1300,60),
(3 ,N'Audífonos',           1, 150,  80,200),
(4 ,N'Monitor 27"',         1, 950, 700,40),
(5 ,N'Mouse Inalámbrico',   1,  70,  35,300),
(6 ,N'Licuadora',           2, 180, 100,80),
(7 ,N'Cafetera',            2, 310, 190,50),
(8 ,N'Aspiradora',          2, 520, 350,30),
(9 ,N'Lámpara LED',         2,  60,  30,150),
(10,N'Pelota de Fútbol',    3,  80,  40,180),
(11,N'Mancuernas 10kg',     3, 120,  70,100),
(12,N'Zapatillas Running',  3, 350, 200,75),
(13,N'Bicicleta',           3,1500,1050,15),
(14,N'Silla Ergonómica',    4, 780, 520,28),
(15,N'Escritorio',          4,1100, 760,12),
(16,N'Resma de Papel A4',   4,  22,  12,500),
(17,N'Impresora Láser',     4, 900, 640,22),
(18,N'Libro de SQL',        5, 120,  60,90),
(19,N'Novela',              5,  65,  30,160),   -- nunca se vende
(20,N'Enciclopedia',        5, 380, 230,18);   -- nunca se vende

INSERT INTO Departamentos VALUES
(1,N'Dirección'),(2,N'Ventas'),(3,N'TI'),(4,N'Finanzas'),(5,N'RRHH');

INSERT INTO Empleados VALUES
(1 ,N'Carlos', N'Mendoza',  1,NULL,'2019-01-15',18000),
(2 ,N'Lucía',  N'Fernández',2,1,   '2019-03-01', 9000),
(3 ,N'Jorge',  N'Ramírez',  3,1,   '2020-02-10', 8500),
(4 ,N'Ana',    N'Torres',   2,2,   '2021-06-01', 4500),
(5 ,N'Luis',   N'Paredes',  2,2,   '2021-09-15', 4500),
(6 ,N'Sofía',  N'Castro',   2,2,   '2022-02-01', 5200),
(7 ,N'Diego',  N'Rojas',    2,2,   '2022-07-18', 4000),
(8 ,N'Camila', N'Herrera',  3,3,   '2022-03-14', 6200),
(9 ,N'Elena',  N'Cruz',     4,1,   '2023-02-20', 5500),
(10,N'Tomás',  N'Aguilar',  5,1,   '2023-08-28', 4800);
GO

/* ============ DATOS CON BUCLE (simple y predecible) ============ */
DECLARE @i INT;

-- 50 clientes (los clientes 41..50 NO tendrán órdenes)
SET @i = 1;
WHILE @i <= 50
BEGIN
    INSERT INTO Clientes VALUES (
        @i,
        CHOOSE(@i % 10 + 1, N'Juan',N'María',N'José',N'Rosa',N'Luis',N'Carmen',N'Miguel',N'Elena',N'Pablo',N'Laura'),
        CHOOSE(@i % 7 + 1,  N'García',N'López',N'Pérez',N'Gómez',N'Díaz',N'Flores',N'Quispe'),
        CHOOSE(@i % 6 + 1,  N'Lima',N'Bogotá',N'Ciudad de México',N'Santiago',N'Buenos Aires',N'Madrid'),
        CHOOSE(@i % 6 + 1,  N'Perú',N'Colombia',N'México',N'Chile',N'Argentina',N'España'),
        CHOOSE(@i % 3 + 1,  N'Consumidor',N'Corporativo',N'Pequeña Empresa'),
        DATEADD(DAY, @i * 5, '2023-01-01')
    );
    SET @i += 1;
END

-- 200 órdenes con 2 líneas de detalle cada una (400 líneas)
SET @i = 1;
WHILE @i <= 200
BEGIN
    INSERT INTO Ordenes VALUES (
        @i,
        (@i * 7) % 40 + 1,                              -- clientes 1..40
        @i % 4 + 4,                                     -- vendedores 4..7
        DATEADD(DAY, (@i * 5) % 730, '2024-01-01'),     -- 2024 y 2025
        CHOOSE(@i % 10 + 1, N'Completada',N'Completada',N'Completada',N'Completada',N'Completada',
                            N'Completada',N'Enviada',N'Enviada',N'Pendiente',N'Cancelada'),
        CHOOSE(@i % 4 + 1,  N'Tarjeta',N'Efectivo',N'Transferencia',N'Yape/Plin')
    );

    -- línea 1
    INSERT INTO DetalleOrdenes (OrdenID,ProductoID,Cantidad,PrecioUnitario,Descuento)
    SELECT @i, p.ProductoID, @i % 5 + 1, p.PrecioLista,
           CHOOSE(@i % 4 + 1, 0, 0, 0.05, 0.10)
    FROM Productos p WHERE p.ProductoID = @i % 18 + 1;

    -- línea 2 (producto distinto al de la línea 1)
    INSERT INTO DetalleOrdenes (OrdenID,ProductoID,Cantidad,PrecioUnitario,Descuento)
    SELECT @i, p.ProductoID, (@i + 2) % 4 + 1, p.PrecioLista,
           CHOOSE((@i + 1) % 4 + 1, 0, 0, 0.05, 0.10)
    FROM Productos p WHERE p.ProductoID = (@i * 3 + 7) % 18 + 1;

    SET @i += 1;
END
GO

SET NOEXEC OFF;
GO
