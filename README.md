# Examen Práctico - MF0226_3
**Módulo:** MF0226_3. Programación de Bases de Datos  
**Unidades Formativas:** UF2175 (Diseño), UF2176 (Definición y Manipulación), UF2177 (Desarrollo en el Entorno)  
**Estudiante:** Maite Mesa Badiola 
**Centro:** Fundación Esplai / SOC (Servei d'Ocupació de Catalunya)  
**Formador:** Oscar Burgos  


## 📋 Descripción General del Proyecto
Este repositorio contiene la solución completa al **Exame Práctico de Evaluación de los Aprendizajes (REF: MF022603EXPP)** para el sistema de gestión hospitalaria de **"L'Hospital Salut Integral"**. 

El objetivo principal ha sido diseñar, implementar, manipular, optimizar y programar una base de datos relacional robusta bajo el motor **PostgreSQL**, garantizando la integridad, consistencia y confidencialidad de los datos sanitarios, siguiendo buenas prácticas de desarrollo y normalización hasta la **Tercera Forma Normal (3FN)**.

---

## 📂 Estructura del Repositorio y Contenidos del Examen

Todas las respuestas, sentencias SQL, explicaciones y justificaciones técnicas se encuentran integradas y documentadas en el script principal del proyecto:

*   **`script_hospital.sql`**: Archivo contenedor de todo el código DDL, DML, DQL, bloques transaccionales, funciones, triggers y el razonamiento técnico.

---

### 📝 Resumen de los Bloques Evaluados

#### **Bloque 1: Diseño y creación de la base de datos (DDL)**
*   **Creación del Schema:** Implementación del esquema aislado `hospital`.
*   **Dominios (`DOMAIN`):** Definición de restricciones reutilizables para correos electrónicos y teléfonos de contacto en España (9 dígitos).
*   **Modelo Entidad-Relación (3FN):** Creación de las tablas normalizadas:
    *   `Especialidad`, `ProfesionalSanitario`, `Paciente`, `HistorialClinico`, `Cita`, `Planta`, `Habitacion`, `Tratamiento`, e `Ingreso`.
*   **Integridad y Restricciones:** Uso de Claves Primarias (`SERIAL PRIMARY KEY`), Claves Foráneas (`FOREIGN KEY`) con políticas de borrado (`ON DELETE CASCADE / RESTRICT`), y validaciones `CHECK` (fechas, estados, costes).
*   **Optimización:** Creación de índices específicos (`idx_cita_fecha`, índice parcial en `Ingreso` para ingresos activos).
*   **Vistas:** Creación de la vista `v_enfermeria_pacientes_ingresados` para facilitar la monitorización clínica por parte de enfermería aplicando el principio de mínimos privilegios.
*   **Modificaciones Estructurales:** Aplicación de sentencias `ALTER TABLE` para añadir columnas de control de estado y restricciones en las habitaciones.

#### **Bloque 2: Manipulación i consulta de datos (DML + DQL)**
*   **Inserción de Datos:** Inserción de un mínimo de 5 registros de prueba por entidad para garantizar la operatividad del sistema.
*   **Resolución de Consultas Complejas (DQL):**
    *   *2.2.1:* Pacientes de Madrid registrados en el último año (`WHERE`, `AND`, intervalos de fecha).
    *   *2.2.2:* Citas de pacientes de Barcelona o con duración superior a 60 minutos (`JOIN`, `OR`).
    *   *2.2.3:* Médicos sin citas asignadas (`NOT IN`).
    *   *2.2.4:* Listado completo médico-paciente-especialidad-diagnóstico (`JOIN` multi-tabla).
    *   *2.2.5:* Listado de todos los pacientes incluyendo los sin citas (`LEFT JOIN`).
    *   *2.2.6:* Análisis de rendimiento de profesionales sanitarios por encima de la media utilizando expresiones de tabla común (**CTE / `WITH`**), `GROUP BY` y funciones de agregación.

#### **Bloque 3: Modificación de datos (DML)**
*   **Actualizaciones (`UPDATE`):**
    *   Incremento del 10% en citas pendientes breves (< 20 min).
    *   Actualización de estados a "Completada" para citas de más de 30 días no canceladas.
    *   Elevación de prioridad a "Alta" para pacientes con más de 5 citas pendientes.
    *   Asignación de ciudad "Sin actividad" a pacientes inactivos.
*   **Eliminaciones (`DELETE`):**
    *   Depuración de historiales clínicos huérfanos y obsoletos (> 5 años).
    *   Eliminación de citas canceladas sin historial asociado.
    *   Eliminación de pacientes sin actividad registrados hace más de 2 años.
*   **Control Transaccional:** Ejecución de todas las modificaciones bajo un bloque de **Transacción (`BEGIN ... COMMIT / ROLLBACK`)**, asegurando la atomicidad e integridad referencial.

#### **Bloque 4: Funciones y Triggers**
*   **Parte A (Funciones PL/pgSQL):**
    *   Desarrollo de la función `obtener_prioridad_paciente(INT)` para evaluar de forma automatizada la prioridad clínica del paciente en función de su volumen de citas pendientes (>10 Alta, 5-10 Media, Resto Baja).
*   **Parte B (Triggers y Auditoría):**
    *   Análisis y detección de errores lógicos y de sintaxis en el trigger proporcionado (`actualizar_camas_disponibles`).
    *   Identificación de riesgos en entorno de producción hospitalario (descuadre de camas libres, derivación errónea de pacientes críticos).
    *   Reescritura correcta del trigger y su función asociada en PL/pgSQL utilizando variables dinámicas (`NEW`) y actualización coherente de estados (`'Ocupada'`).

#### **Bloque 5: Razonamiento técnico**
*   **Análisis Crítico (JOIN vs Subconsultas):** Justificación técnica detallada evaluando:
    1.  *Rendimiento:* Impacto de las subconsultas correlacionadas frente a la optimización por lotes (*set-based*) de los algoritmos de `JOIN` en PostgreSQL.
    2.  *Mantenibilidad:* Duplicidad de código y fragilidad ante cambios estructurales.
    3.  *Legibilidad:* Claridad visual del modelo Entidad-Relación frente a estructuras anidadas complejas ("muñecas rusas").
    4.  *Casos de uso óptimos:* Idoneidad de `JOIN` para combinaciones relacionales y agregaciones, frente a subconsultas para comprobaciones de existencia (`EXISTS`) o comparaciones escalares contra agregados globales.



## ⚙️ Instrucciones de Despliegue y Ejecución

Para desplegar y probar la base de datos completa junto con todas las consultas y pruebas de validación:

1.  **Requisitos previos:** Tener instalado **PostgreSQL** (versión 13 o superior recomendada).
2.  **Crear la base de datos:**
    ```sql
    CREATE DATABASE db_hospital_integral;
    \c db_hospital_integral;
    ```
3.  **Ejecutar el script principal:**
    Importar y ejecutar el archivo `script_hospital.sql` en tu gestor favorito (pgAdmin, DBeaver, psql):
    ```bash
    psql -U postgres -d db_hospital_integral -f script_hospital.sql
    ```
