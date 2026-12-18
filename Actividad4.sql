-- 0. CREACIÓN DE BD_NovaMarket
USE master;
GO

IF DB_ID('BD_NovaMarket') IS NULL
BEGIN
    CREATE DATABASE BD_NovaMarket;
END
GO

ALTER DATABASE BD_NovaMarket SET RECOVERY FULL;
GO

USE BD_NovaMarket;
GO

-- Tablas operativas
IF OBJECT_ID('dbo.Ventas', 'U') IS NOT NULL DROP TABLE dbo.Ventas;
IF OBJECT_ID('dbo.Clientes', 'U') IS NOT NULL DROP TABLE dbo.Clientes;
IF OBJECT_ID('dbo.Productos', 'U') IS NOT NULL DROP TABLE dbo.Productos;
GO

CREATE TABLE dbo.Clientes (
    ClienteID INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(50),
    Apellido NVARCHAR(50),
    Ciudad NVARCHAR(50)
);

CREATE TABLE dbo.Productos (
    ProductoID INT IDENTITY(1,1) PRIMARY KEY,
    NombreProducto NVARCHAR(50),
    Precio MONEY,
    Stock INT
);

CREATE TABLE dbo.Ventas (
    VentaID INT IDENTITY(1,1) PRIMARY KEY,
    ClienteID INT FOREIGN KEY REFERENCES dbo.Clientes(ClienteID),
    ProductoID INT FOREIGN KEY REFERENCES dbo.Productos(ProductoID),
    Cantidad INT,
    FechaVenta DATETIME
);
GO

INSERT INTO dbo.Clientes (Nombre, Apellido, Ciudad)
VALUES 
    ('Carlos', 'Mendoza', 'Lima'),
    ('Lucia', 'Fernandez', 'Arequipa'),
    ('Jorge', 'Paredes', 'Trujillo'),
    ('Mariana', 'Torres', 'Lima'),
    ('Ricardo', 'Gomez', 'Cusco');

INSERT INTO dbo.Productos (NombreProducto, Precio, Stock)
VALUES 
    ('Laptop HP', 2500.00, 15),
    ('Monitor Samsung', 650.00, 25),
    ('Teclado Mecanico', 180.00, 40),
    ('Mouse Inalambrico', 75.00, 50),
    ('Impresora Epson', 820.00, 10);

INSERT INTO dbo.Ventas (ClienteID, ProductoID, Cantidad, FechaVenta)
VALUES 
    (1, 1, 1, '2026-11-10'),
    (1, 4, 2, '2026-11-12'),
    (2, 2, 1, '2026-11-15'),
    (3, 3, 3, '2026-11-18'),
    (4, 5, 1, '2026-11-20');
GO

-- 1. RESPALDO FULL INICIAL
USE master;
GO

BACKUP DATABASE BD_NovaMarket
TO DISK = 'C:\Backups\BD_NovaMarket_FULL.bak'
WITH INIT, NAME = 'Respaldo FULL Inicial NovaMarket';
GO

-- 2. ESTADO ANTES DEL INCIDENTE
USE BD_NovaMarket;
GO

SELECT 'Clientes' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM dbo.Productos
UNION ALL
SELECT 'Ventas', COUNT(*) FROM dbo.Ventas;

SELECT * FROM dbo.Ventas;

SELECT GETDATE() AS HoraAntesDelIncidente;
GO

-- 3. SIMULACIÓN DEL INCIDENTE CONTROLADO
USE BD_NovaMarket;
GO

-- Error simulado: borrado accidental sin WHERE
DELETE FROM dbo.Ventas;

-- Verificar pérdida de registros 
SELECT 'Ventas' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Ventas;
GO

-- 4. PROCEDIMIENTO DE RESTAURACIÓN 
USE master;
GO

ALTER DATABASE BD_NovaMarket SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

RESTORE DATABASE BD_NovaMarket
FROM DISK = 'C:\Backups\BD_NovaMarket_FULL.bak'
WITH RECOVERY, REPLACE;
GO

ALTER DATABASE BD_NovaMarket SET MULTI_USER;
GO

-- 5. VERIFICACIÓN FINAL DE INTEGRIDAD Y DATOS
USE BD_NovaMarket;
GO

DBCC CHECKDB ('BD_NovaMarket') WITH NO_INFOMSGS;

SELECT 'Clientes' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM dbo.Productos
UNION ALL
SELECT 'Ventas', COUNT(*) FROM dbo.Ventas;

SELECT * FROM dbo.Ventas;
GO
