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
