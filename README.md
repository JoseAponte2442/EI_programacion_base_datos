# Actividad 1. Diagnóstico integral y riesgos organizacionales


## Integrantes del equipo

| N° | Nombre completo                      | Correo institucional  | Aporte |
|----|--------------------------------------|-----------------------|--------|
| 1  | Imanol Ponce de León                 | 76221830@mail.isil.pe |  100%  |
| 2  | Jose Manuel Aponte Tanta             | 75619512@mail.isil.pe |  100%  |
| 3  | Andrés Francisco Pimentel Saldaña    | 73213777@mail.isil.pe |  100%    |
| 4  | Jhonn Paul Ccasani Enciso            | 44061898@mail.isil.pe |  0%    |
| 5  | Matias Manuel Solano Pinto           | 74363124@mail.isil.com |  100%    |


## 1. Diagnóstico del caso organizacional
La organización **NovaMarket S.A.C.** administra sus operaciones comerciales —registro de clientes, gestión de catálogo de productos, emisión de pedidos y control de inventario— mediante una base de datos transaccional en **Microsoft SQL Server** denominada `BD_NovaMarket`. 

Debido a que las ventas diarias, la actualización de precios y el descuento de stock dependen directamente de esta base de datos, cualquier interrupción del servicio, alteración no autorizada o pérdida de registros compromete la continuidad operativa, la trazabilidad contable y la atención al cliente.

---

## 2. Identificación y evaluación de riesgos organizacionales
De acuerdo con los escenarios previstos en el sílabo, se identificaron los siguientes riesgos sobre los activos de información de `BD_NovaMarket`:

| Riesgo identificado | Causa / Escenario operativo | Activos afectados | Impacto en el negocio | Mecanismo de mitigación en SQL Server |
| :--- | :--- | :--- | :--- | :--- |
| **Modificaciones incorrectas (`DELETE` / `UPDATE`)** | Ejecución accidental de sentencias de actualización o borrado sin cláusula `WHERE` o con filtros erróneos por parte de un operador o administrador. | Tablas `Productos`, `Clientes`, `Pedidos` y `AuditoriaProductos`. | Pérdida masiva de registros o alteración crítica de precios y saldos de inventario. | Modo de recuperación `FULL`, respaldos periódicos de log (`BACKUP LOG`) y restauración puntual (*Point-in-Time* con `STOPAT`). |
| **Fallo de hardware / almacenamiento** | Daño físico en el disco duro, controladora o servidor donde se alojan los archivos `.mdf` y `.ldf`. | Toda la instancia y archivos físicos de `BD_NovaMarket`. | Indisponibilidad total del sistema de ventas y pérdida de transacciones recientes si no existe respaldo externo. | Estrategia combinada de copias `FULL` y `DIFFERENTIAL` almacenadas fuera de la unidad principal. |
| **Error de software o corrupción lógica** | Caída abrupta del servidor, corte de energía o fallo interno del motor que deje páginas de datos inconsistentes. | Páginas de datos e índices de `BD_NovaMarket`. | Imposibilidad de montar la base de datos o errores de lectura en consultas críticas. | Generación de respaldos con `WITH CHECKSUM`, validación con `RESTORE VERIFYONLY` y diagnóstico con `DBCC CHECKDB`. |
| **Virus o malware (Ransomware)** | Ejecución de software malicioso o intrusión que cifre o elimine archivos locales del servidor. | Archivos de base de datos (`.mdf`, `.ldf`) y respaldos locales sin aislamiento. | Secuestro o destrucción irreversible de la información operativa. | Restricción de permisos mediante roles de base de datos (mínimo privilegio) y resguardo de copias en rutas protegidas/externas. |
| **Desastres físicos** | Siniestros en la infraestructura (incendio, inundación o falla eléctrica grave en el centro de datos). | Infraestructura completa del servidor local. | Paralización prolongada de las operaciones comerciales. | Respaldos completos semanales con copia externa fuera de la ubicación física principal. |

---

## 3. Información crítica que requiere protección
* **Datos maestros (`Clientes` y `Productos`):** Contienen la identidad fiscal (`Documento`), datos de contacto, precios unitarios vigentes y existencias físicas (`Stock`). Su alteración afecta directamente la facturación.
* **Datos transaccionales (`Pedidos` y `DetallePedido`):** Representan el historial financiero y compromiso comercial de cada venta realizada. No toleran pérdida de registros ni inconsistencias entre cabecera y detalle.
* **Trazabilidad y control (`AuditoriaProductos`):** Registra el historial de variaciones de precio, el usuario ejecutor (`SUSER_SNAME()`) y la fecha exacta del cambio para auditoría interna.

---

## 4. Contribución de los componentes previos y mapa de arquitectura SQL Server
La solución integra los componentes desarrollados hasta el corte para proteger la integridad, disponibilidad y confidencialidad de los datos antes, durante y después de un incidente:

```text
+-----------------------------------------------------------------------------------+
|                        ARQUITECTURA INTEGRAL - BD_NovaMarket                      |
+-----------------------------------------------------------------------------------+
|                                                                                   |
|  [1. MODELO FÍSICO E INTEGRIDAD (Sesiones 1-4)]                                   |
|   ├── Tablas normalizadas: Clientes, Productos, Pedidos, DetallePedido            |
|   └── Restricciones: PK, FK, UNIQUE (Documento, SKU), CHECK (Precio > 0, Stock>=0)|
|                                         │                                         |
|                                         ▼                                         |
|  [2. CONSULTAS, VISTAS E ÍNDICES (Sesiones 5-7)]                                  |
|   ├── Índices No Agrupados: IX_Pedidos_Fecha, IX_Clientes_Documento               |
|   ├── Vista Operativa: vw_ResumenVentas (consulta consolidada sin exponer tablas) |
|   └── Consultas de validación: conteo de filas y verificación de saldos           |
|                                         │                                         |
|                                         ▼                                         |
|  [3. AUTOMATIZACIÓN Y CONTROL DE ACCESO (Sesiones 9-13)]                          |
|   ├── Transacciones explícitas: sp_RegistrarPedidoSimple (BEGIN TRAN / ROLLBACK)  |
|   ├── Función escalar: fn_CalcularSubtotal (estandarización de cálculo)           |
|   ├── Trigger de auditoría: trg_AuditoriaCambioPrecio -> AuditoriaProductos       |
|   └── Seguridad de acceso: rol_OperadorVentas (principio de mínimo privilegio)    |
|                                         │                                         |
|                                         ▼                                         |
|  [4. CONTINUIDAD Y RECUPERACIÓN (Sesiones 14-15)]                                 |
|   ├── Modo de recuperación: FULL (trazabilidad completa en log de transacciones)  |
|   ├── Estrategia de respaldos: FULL (semanal) + DIFF (diario) + LOG (cada 2h)     |
|   └── Protocolo de restauración: Tail-Log + secuencia de restauración + STOPAT    |
|                                                                                   |
+-----------------------------------------------------------------------------------+

```
# Actividad 2. Diseño de la estrategia de copias de seguridad

### 1. Estrategia de copias de seguridad para `BD_NovaMarket`

Para proteger `BD_NovaMarket` y mantener coherencia con los activos críticos y riesgos identificados en la Actividad 1 (**NovaMarket S.A.C.**), la estrategia combina tres tipos de respaldo bajo el modo de recuperación `FULL`:

* **Copia completa (`FULL`):** respalda la base de datos íntegra (`Clientes`, `Productos`, `Pedidos`, `DetallePedido`, `AuditoriaProductos` y sus objetos asociados) de forma semanal (por ejemplo, cada domingo) y antes de cambios relevantes. Responde principalmente a fallos de hardware/almacenamiento y desastres físicos al establecer una base íntegra de partida.
* **Copia diferencial (`DIFFERENTIAL`):** respalda únicamente los datos modificados desde la última copia completa, ejecutándose diariamente al cierre de operaciones. Acorta los tiempos de recuperación ante fallos de almacenamiento o corrupción lógica sin tener que reaplicar todos los registros de log de la semana.
* **Copia de registro de transacciones (`LOG`):** respalda el log de transacciones cada 2 horas en horario comercial (y permite restaurar hasta un punto específico). Responde directamente a modificaciones incorrectas (`UPDATE`/`DELETE` mal filtrados) o errores operativos recientes, minimizando la pérdida de datos en tablas críticas de ventas, stock y auditoría.
* **Resguardo externo y control de integridad:** las copias se almacenan fuera de la ruta principal del servidor y se validan mediante comprobación de integridad para mitigar riesgos de ransomware y corrupción lógica.

### 2. Procedimiento reproducible en SSMS

Siguiendo la dinámica de trabajo en SQL Server Management Studio (SSMS) vista en clase —conectarse a la instancia, ubicar la base de datos en el *Explorador de objetos* y usar el menú contextual en **Tareas** (*Tasks*) o un editor de consultas— el procedimiento se ejecuta de la siguiente manera:

1. Conectarse a la instancia de SQL Server en SSMS y localizar `BD_NovaMarket` dentro de *Bases de datos* (*Databases*).
2. Verificar en las propiedades de `BD_NovaMarket` que el modo de recuperación esté configurado en `FULL`.
3. Hacer clic derecho sobre `BD_NovaMarket`, entrar en **Tareas** (*Tasks*) y seleccionar la opción de copia de seguridad para generar el archivo de respaldo (`.bak` o `.trn`) en la ruta definida, activando la verificación al finalizar.
4. En caso de respaldar o replicar datos de tablas específicas para pruebas o cortes puntuales, aplicar las buenas prácticas revisadas en el curso: evitar `SELECT ... INTO` en producción por el bloqueo que genera en las tablas del sistema y optar por crear la tabla destino y cargarla con `INSERT INTO ... SELECT ...`, o emplear los asistentes de importación/exportación de SSMS según corresponda.

### 3. Evidencias de la copia de seguridad

* **Evidencia de ejecución:** captura de SSMS mostrando el proceso completado sin errores (en el asistente o en la pestaña *Messages* al ejecutar la copia).
* **Evidencia del archivo generado:** captura de la carpeta de destino donde se visualice el archivo de respaldo creado con su fecha, hora y tamaño.
* **Evidencia de validación:** captura comprobando que el respaldo es válido y que las tablas principales de `BD_NovaMarket` mantienen su integridad y conteo de registros tras la operación.






# Actividad 3. Selección del modo de recuperación

Hecha por Andrés Francisco Pimentel Saldaña

## 1. Comparación de los modos de recuperación en SQL Server

En las clases 14 y 15 trabajamos principalmente con los modos completo (`FULL`) y simple (`SIMPLE`). Como la evaluación pide comparar los tres que existen en SQL Server, también revisamos el de registro masivo (`BULK_LOGGED`) para decidir cuál le conviene más a `BD_NovaMarket` (*NovaMarket S.A.C.*).

| Aspecto | Completa (`FULL`) | Registro masivo (`BULK_LOGGED`) | Simple (`SIMPLE`) |
| :--- | :--- | :--- | :--- |
| Qué guarda en el `.ldf` | Todas las transacciones completas. | Las operaciones normales completas y lo mínimo en cargas masivas (por ejemplo, `BULK INSERT` o `SELECT INTO`). | Registra lo mínimo y va liberando el espacio del log solo después del `COMMIT`. |
| ¿Permite `BACKUP LOG`? | Sí. | Sí. | No, porque SQL Server lo trunca automáticamente. |
| Restaurar a un punto en el tiempo (`STOPAT`) | Sí, a cualquier momento dentro de la cadena de respaldos. | Solo en parte. Si el backup del log incluye una operación masiva, no deja detenerse en un punto intermedio de ese archivo (solo al final). | No. Solo se puede volver al último backup completo o diferencial. |
| Riesgo de perder datos | Bajo, siempre que se haga backup del log seguido. | Bajo en el día a día, pero mayor si falla un archivo de datos después de una carga masiva sin respaldo. | Alto, porque se pierde todo lo que pasó desde el último backup completo o diferencial. |
| Espacio que usa el `.ldf` | Puede crecer bastante si uno se olvida de respaldar el log. | Crece menos en cargas masivas, pero igual hay que respaldar el log para liberar espacio. | Bajo, usa menos disco. |
| Mantenimiento | Mayor, porque hay que programar y cuidar la secuencia de backups del log. | Alto, porque hay que estar pendiente de cuándo se hacen cargas masivas. | Bajo, casi no pide administración. |
| Velocidad en cargas masivas | Un poco más lenta, ya que escribe todo en el log. | Más rápida por el registro mínimo. | Rápida por el registro mínimo. |
| ¿Sirve para `BD_NovaMarket`? | Sí, es el que elegimos. | Solo serviría para una carga grande puntual. | No conviene para las ventas diarias. |

## 2. Qué modo elegimos y por qué

Para **`BD_NovaMarket`** decidimos usar el **modo de recuperación completa (`FULL`)**.

* **Por qué descartamos `SIMPLE`:** en *NovaMarket S.A.C.* los datos cambian todos los días (clientes, precios, stock, pedidos y el historial en `AuditoriaProductos`). Si usamos `SIMPLE` y pasa el problema más común que identificamos en la Actividad 1 (por ejemplo, un `DELETE` o `UPDATE` sin `WHERE`), perderíamos todas las ventas hechas después del último backup completo o diferencial porque no habría backup del log ni forma de volver a un minuto antes del error.
* **Por qué descartamos `BULK_LOGGED` como fijo:** el negocio no se dedica solo a subir archivos gigantes por lotes, sino a registrar ventas todo el día. Si lo dejamos en `BULK_LOGGED`, cuando se ejecute alguna operación masiva perderíamos la opción de restaurar a un punto exacto en ese intervalo de log. Como vimos en la sesión 13 con el permiso `BULK INSERT` (rol `bulkadmin`), solo valdría la pena cambiar a `BULK_LOGGED` un momento para una carga grande inicial y luego regresar rápido a `FULL` haciendo un backup.
* **Por qué nos quedamos con `FULL`:**
  * Es el único que nos deja aplicar los backups de log cada 2 horas de la Actividad 2 y usar `STOPAT` para deshacer un borrado o actualización equivocada sin perder las ventas buenas del día.
  * También protege los cambios que guarda el trigger `trg_AuditoriaCambioPrecio` en `AuditoriaProductos`, junto con el resto de operaciones.
  * Va de la mano con lo que planteó el grupo en las actividades 1 y 2 (`FULL` semanal + `DIFFERENTIAL` diario + `LOG` cada 2 horas).

## 3. Qué implica trabajar en modo `FULL`

Elegir `FULL` nos da más seguridad, pero también nos obliga a cuidar algunas cosas en la práctica:

1. **No olvidarse de respaldar el log:** como SQL Server no borra el registro de transacciones solo, el archivo `.ldf` puede seguir creciendo hasta llenar el disco. Por eso es clave hacer el `BACKUP LOG` cada 2 horas que pusimos en la Actividad 2.
2. **No romper la cadena de respaldos:** los backups tienen que seguir un orden (`FULL` base, luego `DIFFERENTIAL` y los `LOG`). Si alguien cambia el modo a `SIMPLE` y después regresa a `FULL`, la cadena anterior deja de servir y toca sacar un nuevo backup completo. Por eso (siguiendo la idea de privilegios mínimos de la sesión 13) un usuario operativo como `rol_OperadorVentas` no debería poder cambiar esta configuración.
3. **Hacer el primer backup completo:** poner la base en `FULL` no basta por sí solo; SQL Server empieza a llevar la cadena real del log recién después del primer `BACKUP DATABASE` completo.
4. **Aceptar un poco más de uso de disco:** guardar todo detalle en el log escribe más datos que en `SIMPLE`, pero para una tienda donde cada pedido y cambio de stock importa, ese espacio extra vale la pena.

## 4. Configuración y verificación del modelo elegido

### Por script T-SQL (`sql/03_modo_recuperacion.sql`)

Primero debe estar creada `BD_NovaMarket`. Se usa `USE master;` porque el script consulta `sys.databases` y cambia una propiedad general de la base con `ALTER DATABASE`.

```sql
-- Actividad 3: Configuración y verificación del modo de recuperación

USE master;
GO

-- Ver en qué modo está antes de aplicar cambios
SELECT
    name AS BaseDeDatos,
    recovery_model_desc AS ModoActual,
    state_desc AS Estado
FROM sys.databases
WHERE name = 'BD_NovaMarket';
GO

-- Poner la base en modo FULL si ya existe en la instancia
IF DB_ID('BD_NovaMarket') IS NOT NULL
BEGIN
    ALTER DATABASE BD_NovaMarket SET RECOVERY FULL;
    PRINT 'BD_NovaMarket quedó configurada en modo FULL.';
END
ELSE
BEGIN
    PRINT 'No se encontró BD_NovaMarket. Ejecuta primero el script que la crea.';
END
GO

-- Volver a consultar para comprobar que quedó en FULL
SELECT
    name AS BaseDeDatos,
    recovery_model_desc AS ModoVerificado,
    state_desc AS Estado
FROM sys.databases
WHERE name = 'BD_NovaMarket';
GO
```

### Desde la interfaz de SSMS 22

1. Conectarse a la instancia en SSMS 22 y abrir **Bases de datos** en el Explorador de objetos.
2. Clic derecho en **`BD_NovaMarket`** y entrar a **Propiedades**.
3. Ir a **Opciones** en el menú de la izquierda.
4. En **Modo de recuperación**, revisar que salga **Completa** (si sale otro, cambiarlo) y darle a **Aceptar**.

## 5. Evidencias

* **Resultado en T-SQL:** captura de SSMS 22 mostrando `BD_NovaMarket`, `FULL` y `ONLINE` en la pestaña *Resultados*, y el mensaje sin errores en *Mensajes*.
### RESULTADO 1: 
<img width="619" height="903" alt="{B45B6935-9C08-45CB-BAD8-2CE1AA5B82F1}" src="https://github.com/user-attachments/assets/5b329cc7-5751-400e-976a-80a0a1fe77f0" />



* **Propiedades en SSMS 22:** captura de *Propiedades de Bases de Datos → Opciones* con **Modo de recuperación** en **Completo**.
### RESULTADO 2: 
<img width="736" height="275" alt="{6CAC51CE-2A0B-4899-82CE-0120A4DD7789}" src="https://github.com/user-attachments/assets/d1a0ebdf-ef59-4f80-8200-e516eb98034b" />






# Actividad 4:
**Responsable:** Matias Manuel Solano Pino

Para demostrar que la estrategia de respaldo funciona de manera real y reproducible, se ejecutó un ciclo completo de contingencia controlada sobre la base de datos **`BD_NovaMarket`** (configurada en modo de recuperación `FULL`):

#### 1. Preparación y estado inicial
* Se creó la base de datos `BD_NovaMarket` con las tablas operativas `dbo.Clientes`, `dbo.Productos` y `dbo.Ventas`, cargando **5 registros de prueba** en cada tabla.
* Se generó un respaldo completo inicial en `C:\Backups\BD_NovaMarket_FULL.bak`:
  ```sql
  BACKUP DATABASE BD_NovaMarket
  TO DISK = 'C:\Backups\BD_NovaMarket_FULL.bak'
  WITH INIT, NAME = 'Respaldo FULL Inicial NovaMarket';
  ```
* Se ejecutaron consultas de validación para documentar los conteos antes del incidente (`5` registros por tabla) y registrar la fecha/hora exacta previa al error:
  ```sql
  SELECT 'Clientes' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Clientes
  UNION ALL
  SELECT 'Productos', COUNT(*) FROM dbo.Productos
  UNION ALL
  SELECT 'Ventas', COUNT(*) FROM dbo.Ventas;

  SELECT GETDATE() AS HoraAntesDelIncidente;
  ```

#### 2. Simulación del incidente controlado
* Se simuló un error operativo frecuente ejecutando un borrado accidental sin cláusula `WHERE` en `dbo.Ventas` y se verificó la pérdida total de los registros (`0` filas):
  ```sql
  DELETE FROM dbo.Ventas;

  SELECT 'Ventas' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Ventas;
  ```

#### 3. Procedimiento de restauración
Desde la base `master`, se cerraron las conexiones activas, se restauró la base de datos desde el respaldo `FULL` y se devolvió a modo multiusuario:
```sql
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
```

#### 4. Verificación final
* Se validó la integridad física y lógica de la base de datos con `DBCC CHECKDB` y se repitieron las consultas de conteo, comprobando que `dbo.Ventas` recuperó sus **5 registros** exactamente como estaban antes del incidente:
  ```sql
  USE BD_NovaMarket;
  GO

  DBCC CHECKDB ('BD_NovaMarket') WITH NO_INFOMSGS;

  SELECT 'Clientes' AS Tabla, COUNT(*) AS TotalRegistros FROM dbo.Clientes
  UNION ALL
  SELECT 'Productos', COUNT(*) FROM dbo.Productos
  UNION ALL
  SELECT 'Ventas', COUNT(*) FROM dbo.Ventas;
  ```

#### Evidencias de la Actividad 4
*  Creación del respaldo FULL inicial.
  <img width="1488" height="909" alt="image" src="https://github.com/user-attachments/assets/87d4e511-210a-4342-ad4e-c84a291f6e19" />

*  Conteos iniciales y fecha/hora antes del error.
  <img width="1489" height="906" alt="image" src="https://github.com/user-attachments/assets/c0a49664-411e-4bf5-9dc0-02cc0de927c2" />

*  Ejecución de `DELETE` sin `WHERE` en `Ventas` y pérdida de datos.
  <img width="1489" height="914" alt="image" src="https://github.com/user-attachments/assets/d184131c-d6e5-4d29-b590-3321ca753fe8" />

*  Mensajes de `RESTORE DATABASE` exitoso en SSMS.
  <img width="1488" height="911" alt="image" src="https://github.com/user-attachments/assets/edb1ebfe-bb03-46cb-a5c0-5ec4a29ca3e2" />

*  Resultado de `DBCC CHECKDB` y conteos recuperados.
  <img width="1490" height="902" alt="image" src="https://github.com/user-attachments/assets/24d0e663-8dcb-4f42-8008-f70cb218c3d5" />



