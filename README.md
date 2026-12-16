# Actividad 1. Diagnóstico integral y riesgos organizacionales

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
# Actividad 2. Diseño de la estrategia de copias de seguridad (`BD_NovaMarket`)

## 1. Contexto y objetivo
La organización **NovaMarket S.A.C.** gestiona sus operaciones comerciales diarias (clientes, catálogo de productos, emisión de pedidos, control de inventario y auditoría de precios) sobre la base de datos transaccional **`BD_NovaMarket`** en **Microsoft SQL Server**. 

Con base en el diagnóstico de riesgos elaborado en la **Actividad 1**, se diseña una estrategia razonada y reproducible de copias de seguridad bajo el modelo de recuperación **`FULL`**, orientada a garantizar la continuidad del servicio, minimizar la pérdida de datos (RPO) y reducir los tiempos de recuperación (RTO) frente a fallos operativos, lógicos, de hardware o desastres físicos.

---

## 2. Estrategia razonada de copias de seguridad

La estrategia combina respaldos completos, diferenciales y de registro de transacciones, complementados con controles de verificación de integridad y aislamiento de almacenamiento:

| Tipo de copia | Qué se respalda | Cuándo se ejecuta | Por qué responde a los riesgos identificados (Actividad 1) |
| :--- | :--- | :--- | :--- |
| **Copia Completa (`FULL`)** | Base de datos completa `BD_NovaMarket` (archivos físicos `.mdf`/`.ndf`, estructura de tablas `Clientes`, `Productos`, `Pedidos`, `DetallePedido` y `AuditoriaProductos`, vistas como `vw_ResumenVentas`, índices, procedimientos, triggers y porción activa del log). | **Semanalmente** (domingos en ventana de baja demanda operativa) y antes de mantenimientos o cambios estructurales mayores. | Establece la línea base íntegra para reconstruir la base de datos ante **fallo de hardware/almacenamiento** o **desastres físicos**, permitiendo mantener copias fuera de la infraestructura local principal. |
| **Copia Diferencial (`DIFFERENTIAL`)** | Únicamente las extensiones de datos modificadas desde la última copia `FULL` ejecutada. | **Diariamente** al cierre de las operaciones comerciales. | Acelera el proceso de restauración ante un **fallo de hardware/almacenamiento** o **corrupción lógica**, evitando reaplicar todos los logs de la semana completa desde el último respaldo `FULL`. |
| **Copia de Log de Transacciones (`TRANSACTION LOG`)** | Segmentos activos del registro de transacciones (`.ldf`) generados desde el último respaldo de log, permitiendo además controlar el crecimiento del archivo de log. | **Cada 2 horas** durante el horario de atención comercial (además de un respaldo de cola / *Tail-Log* previo a cualquier restauración). | Habilita la recuperación puntual (*Point-in-Time*) para revertir **modificaciones incorrectas (`DELETE` / `UPDATE`)** o errores humanos recientes sin perder las ventas válidas posteriores. |
| **Verificación de integridad y resguardo aislado** | Validación mediante suma de comprobación (`CHECKSUM`), verificación de legibilidad del respaldo, diagnóstico lógico de páginas y almacenamiento en ruta protegida/externa. | **Inmediatamente después** de cada respaldo (verificación) y mediante políticas de retención externa. | Mitiga **error de software o corrupción lógica** al detectar páginas dañadas antes de necesitar el respaldo, y protege contra **virus o malware (Ransomware)** al aislar las copias de los discos locales del servidor. |

---

## 3. Procedimiento reproducible en SQL Server Management Studio (SSMS)

Para garantizar que el procedimiento sea estandarizado y reproducible por el equipo de administración de base de datos, se utiliza la interfaz gráfica y asistentes nativos de **SQL Server Management Studio (SSMS)**:

### Paso 1: Conexión y verificación del modelo de recuperación
1. Iniciar **SQL Server Management Studio (SSMS)** y conectarse a la instancia correspondiente en el *Object Explorer*.
2. Expandir el nodo **Databases**, ubicar **`BD_NovaMarket`**, hacer clic derecho y seleccionar **Properties**.
3. En la sección **Options**, confirmar que el parámetro **Recovery model** esté configurado en **`Full`** (requisito indispensable para realizar copias del registro de transacciones y recuperación puntual).

### Paso 2: Ejecución del asistente de copia de seguridad (`Back Up Database`)
1. En el *Object Explorer*, hacer clic derecho sobre **`BD_NovaMarket`** -> **Tasks** -> **Back Up...**.
2. En la pestaña **General**:
   * **Database:** verificar que esté seleccionada `BD_NovaMarket`.
   * **Recovery model:** confirmar visualización en `FULL`.
   * **Backup type:** seleccionar **`Full`** para la copia base semanal (o **`Differential`** / **`Transaction Log`** según corresponda al cronograma).
   * **Backup component:** seleccionar **`Database`**.
   * **Destination:** seleccionar **Disk** y especificar la ruta protegida donde se almacenará el archivo (`.bak` para copias completas/diferenciales y `.trn` para copias de log), identificándolo con fecha y tipo de respaldo.
3. En la pestaña **Media Options**:
   * Seleccionar la opción de sobrescritura o anexado según la política del medio (por ejemplo, *Back up to a new media set, and erase all existing backup sets* para archivos individuales por corte).
   * En la sección **Reliability**, marcar las casillas **Verify backup when finished** y **Perform checksum before writing to media**.
4. En la pestaña **Backup Options**:
   * Asignar un nombre descriptivo en **Name** (ejemplo: `BD_NovaMarket - Respaldo Completo`) y configurar la compresión si la edición del motor lo permite.
5. Hacer clic en **OK** para iniciar la ejecución y esperar el mensaje de confirmación del asistente (*The backup of database 'BD_NovaMarket' completed successfully*).

### Paso 3: Consideraciones operativas para respaldos de tablas o cortes específicos
* Cuando se requiera extraer o respaldar datos puntuales de tablas específicas hacia otra base de datos de contingencia o auditoría, utilizar el asistente **Tasks -> Import Data... / Export Data...** (*SQL Server Import and Export Wizard*), verificando el mapeo de columnas y restricciones de integridad referencial (`PK`, `FK`, `UNIQUE`, `CHECK`).
* Evitar operaciones que generen bloqueos innecesarios sobre tablas del sistema durante horarios pico de ventas y validar siempre el conteo de registros críticos (`Clientes`, `Productos`, `Pedidos`, `DetallePedido`, `AuditoriaProductos`).

---
