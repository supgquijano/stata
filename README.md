# Replicación y Extensión: Brecha de Género en los Ingresos Laborales en Perú (1997-2022)

Este repositorio contiene el código fuente y los resultados de la replicación del estudio de **Urquidi, Chalup y Serrate (BID, 2023)** sobre la evolución de la brecha salarial de género en el Perú. El proyecto fue desarrollado como parte del Laboratorio de Econometría (Stata) en la Pontificia Universidad Católica del Perú (2026-0).

##  Resumen del Proyecto
El trabajo analiza la disparidad de ingresos laborales entre hombres y mujeres utilizando la **Encuesta Nacional de Hogares (ENAHO)**. A diferencia del estudio original, este proyecto implementa:
- **Extensión Temporal:** Inclusión del año 2022.
- **Robustez Metodológica:** Descomposición no paramétrica de Ñopo con inferencia mediante *Bootstrapping*.
- **Tratamiento de Datos:** Uso de salarios logarítmicos e imputados para mitigar el sesgo de valores atípicos.

## Estructura del Repositorio
- `DO/`: Contiene el archivo `entrega_final_modelos.do`, el script maestro que ejecuta todo el análisis.
- `DATA/`: 
  - `Enaho01A_500_1997_2022_subset.dta`: Versión procesada y optimizada para el análisis de serie larga.
  - *Nota: Las bases de datos crudas (raw) del INEI no se incluyen por limitaciones de almacenamiento, pero son descargables desde el portal de microdatos del INEI.*
- `OUTPUT/`: Gráficos (`coefplot`, evolución temporal) y tablas en formato RTF/CSV.
- `LOGS/`: Archivo `.smcl` con la trazabilidad completa de los resultados.
- `DOCUMENT/`: Informe final en PDF con la interpretación económica detallada.

##  Requisitos Técnicos
Para ejecutar el código, se requiere **Stata 16 o superior** y los siguientes paquetes (instalables vía `ssc install` dentro del do-file):
- `oaxaca`, `nopo`, `kmatch`, `moremata`, `estout`, `coefplot`.

##  Hallazgos Principales
1. **Paradoja de Dotaciones:** Las mujeres peruanas poseen mejores características observables (educación), lo que resulta en un componente explicado negativo en la descomposición de Oaxaca-Blinder.
2. **Persistencia de la Discriminación:** El componente no explicado (discriminación pura) domina la brecha y se mantiene significativo incluso tras controlar por choques externos como el COVID-19.
3. **Robustez:** La metodología de Ñopo confirma los resultados de Oaxaca-Blinder, validando que la brecha persiste al comparar individuos en el soporte común.



---
