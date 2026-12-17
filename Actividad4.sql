
-- 1. CREACIÓN DE LA BASE DE DATOS Y TABLAS
USE master;
GO

IF DB_ID('EmpresaComercialDB') IS NOT NULL
BEGIN
    ALTER DATABASE EmpresaComercialDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE EmpresaComercialDB;
END
GO

CREATE DATABASE EmpresaComercialDB;
GO

-- Configurar el modo de recuperación en FULL
ALTER DATABASE EmpresaComercialDB SET RECOVERY FULL;
GO

USE EmpresaComercialDB;
GO

CREATE TABLE dbo.Clientes (
    ClienteID INT IDENTITY(1,1) PRIMARY KEY,
    Nombres NVARCHAR(100) NOT NULL,
    Correo NVARCHAR(120) UNIQUE NOT NULL,
    Telefono NVARCHAR(20) NULL,
    FechaRegistro DATETIME DEFAULT GETDATE()
);
GO

CREATE TABLE dbo.Productos (
    ProductoID INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(100) NOT NULL,
    Categoria NVARCHAR(50) NOT NULL,
    Precio DECIMAL(10,2) NOT NULL CHECK (Precio > 0),
    Stock INT NOT NULL CHECK (Stock >= 0)
);
GO

CREATE TABLE dbo.Operaciones (
    OperacionID INT IDENTITY(1,1) PRIMARY KEY,
    ClienteID INT NOT NULL,
    ProductoID INT NOT NULL,
    Cantidad INT NOT NULL CHECK (Cantidad > 0),
    Total DECIMAL(12,2) NOT NULL CHECK (Total >= 0),
    FechaOperacion DATETIME DEFAULT GETDATE(),
    CONSTRAINT FK_Operaciones_Clientes FOREIGN KEY (ClienteID) REFERENCES dbo.Clientes(ClienteID),
    CONSTRAINT FK_Operaciones_Productos FOREIGN KEY (ProductoID) REFERENCES dbo.Productos(ProductoID)
);
GO

-- 2. INSERCIÓN DE DATOS DE PRUEBA
INSERT INTO dbo.Clientes (Nombres, Correo, Telefono) VALUES
('Ana Torres', 'ana.torres@ejemplo.com', '999111222'),
('Carlos Ruiz', 'carlos.ruiz@ejemplo.com', '999333444'),
('Lucia Mendez', 'lucia.mendez@ejemplo.com', '999555666'),
('Diego Paredes', 'diego.paredes@ejemplo.com', '999777888'),
('Sofia Castro', 'sofia.castro@ejemplo.com', '999000111');
GO

INSERT INTO dbo.Productos (Nombre, Categoria, Precio, Stock) VALUES
('Laptop Empresarial 15"', 'Tecnologia', 3200.00, 15),
('Monitor 24" Full HD', 'Tecnologia', 650.00, 30),
('Teclado Mecanico', 'Accesorios', 220.00, 50),
('Mouse Inalambrico', 'Accesorios', 95.00, 80),
('Silla Ergonomica', 'Oficina', 780.00, 12);
GO

INSERT INTO dbo.Operaciones (ClienteID, ProductoID, Cantidad, Total) VALUES
(1, 1, 1, 3200.00),
(2, 2, 2, 1300.00),
(3, 3, 1, 220.00),
(4, 4, 3, 285.00),
(5, 5, 1, 780.00);
GO

-- 3. RESPALDO FULL INICIAL 
BACKUP DATABASE EmpresaComercialDB
TO DISK = 'C:\Backups\EmpresaComercialDB_FULL.bak'
WITH INIT, NAME = 'Respaldo FULL Inicial';
GO

-- 4. ESTADO ANTES DEL INCIDENTE
USE EmpresaComercialDB;
GO

SELECT 'Clientes' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM dbo.Productos
UNION ALL
SELECT 'Operaciones', COUNT(*) FROM dbo.Operaciones;

SELECT * FROM dbo.Operaciones;

SELECT GETDATE() AS HoraAntesDelIncidente;
GO

-- 5. SIMULACIÓN DEL INCIDENTE CONTROLADO
USE EmpresaComercialDB;
GO

-- Error simulado: borrado accidental sin WHERE
DELETE FROM dbo.Operaciones;

-- Verificar pérdida de registros
SELECT 'Operaciones' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Operaciones;
GO

-- 6. PROCEDIMIENTO DE RESTAURACIÓN 
USE master;
GO

-- Cerrar conexiones activas
ALTER DATABASE EmpresaComercialDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

-- Restaurar desde el respaldo FULL
RESTORE DATABASE EmpresaComercialDB
FROM DISK = 'C:\Backups\EmpresaComercialDB_FULL.bak'
WITH RECOVERY, REPLACE;
GO

-- Volver a modo multiusuario
ALTER DATABASE EmpresaComercialDB SET MULTI_USER;
GO

-- 7. VERIFICACIÓN FINAL DE INTEGRIDAD Y DATOS
USE EmpresaComercialDB;
GO

-- Validar integridad física y lógica
DBCC CHECKDB ('EmpresaComercialDB') WITH NO_INFOMSGS;

-- Comprobar que los datos volvieron a su estado original
SELECT 'Clientes' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Clientes
UNION ALL
SELECT 'Productos', COUNT(*) FROM dbo.Productos
UNION ALL
SELECT 'Operaciones', COUNT(*) FROM dbo.Operaciones;

SELECT * FROM dbo.Operaciones;
GO