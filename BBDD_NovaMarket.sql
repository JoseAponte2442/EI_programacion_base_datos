USE master;
GO

IF DB_ID(N'BD_NovaMarket') IS NULL
BEGIN
    CREATE DATABASE [BD_NovaMarket];
END
GO

ALTER DATABASE [BD_NovaMarket] SET RECOVERY FULL;
GO

USE [BD_NovaMarket];
GO

-- 1. Tablas operativas
CREATE TABLE dbo.Clientes (
    ClienteID      INT IDENTITY(1,1) PRIMARY KEY,
    Nombre         NVARCHAR(120) NOT NULL,
    Correo         NVARCHAR(150) NULL,
    Estado         BIT NOT NULL DEFAULT 1,
    FechaRegistro  DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);

CREATE TABLE dbo.Productos (
    ProductoID     INT IDENTITY(1,1) PRIMARY KEY,
    Nombre         NVARCHAR(120) NOT NULL,
    Precio         DECIMAL(12,2) NOT NULL CHECK (Precio >= 0),
    Stock          INT NOT NULL CHECK (Stock >= 0),
    Activo         BIT NOT NULL DEFAULT 1
);

CREATE TABLE dbo.Pedidos (
    PedidoID       INT IDENTITY(1,1) PRIMARY KEY,
    ClienteID      INT NOT NULL REFERENCES dbo.Clientes(ClienteID),
    FechaPedido    DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    Total          DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (Total >= 0),
    Estado         VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE'
);

CREATE TABLE dbo.DetallePedido (
    DetalleID      INT IDENTITY(1,1) PRIMARY KEY,
    PedidoID       INT NOT NULL REFERENCES dbo.Pedidos(PedidoID),
    ProductoID     INT NOT NULL REFERENCES dbo.Productos(ProductoID),
    Cantidad       INT NOT NULL CHECK (Cantidad > 0),
    PrecioUnitario DECIMAL(12,2) NOT NULL CHECK (PrecioUnitario >= 0)
);

-- 2. Tablas de auditoría
CREATE TABLE dbo.AuditoriaProductos (
    AuditoriaID    INT IDENTITY(1,1) PRIMARY KEY,
    ProductoID     INT NOT NULL,
    NombreProducto NVARCHAR(120) NOT NULL,
    Operacion      VARCHAR(10) NOT NULL,
    FechaEvento    DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    UsuarioSQL     SYSNAME NOT NULL DEFAULT SUSER_SNAME()
);

CREATE TABLE dbo.AuditoriaPrecios (
    AuditoriaPrecioID INT IDENTITY(1,1) PRIMARY KEY,
    ProductoID        INT NOT NULL,
    NombreProducto    NVARCHAR(120) NOT NULL,
    PrecioAnterior    DECIMAL(12,2) NOT NULL,
    PrecioNuevo       DECIMAL(12,2) NOT NULL,
    FechaCambio       DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);

-- 3. Tabla auxiliar para simulacros de recuperación (estilo clase)
CREATE TABLE dbo.ControlRecuperacion (
    Id          INT PRIMARY KEY,
    AntesBueno  DATETIME2 NULL,
    AntesError  DATETIME2 NULL
);

INSERT INTO dbo.ControlRecuperacion (Id) VALUES (1);
GO

-- 4. Datos semilla mínimos para probar consultas, triggers, SPs y backups
INSERT INTO dbo.Clientes (Nombre, Correo)
VALUES (N'Cliente Demo', N'demo@novamarket.pe');

INSERT INTO dbo.Productos (Nombre, Precio, Stock)
VALUES (N'Café Orgánico 500g', 28.50, 50),
       (N'Aceite de Oliva 1L', 42.00, 30);

INSERT INTO dbo.Pedidos (ClienteID, Total, Estado)
VALUES (1, 70.50, 'CONFIRMADO');

INSERT INTO dbo.DetallePedido (PedidoID, ProductoID, Cantidad, PrecioUnitario)
VALUES (1, 1, 1, 28.50),
       (1, 2, 1, 42.00);
GO