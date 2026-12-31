# Verificaciones metodológicas pendientes y pruebas de sensibilidad

Ejecutar `EE_desagregado.do` con la base original y sincronizar el repositorio únicamente después de revisar los archivos generados. La especificación de referencia y su exportación LaTeX no se sustituyen por resultados de sensibilidad.

## Archivos de diagnóstico (directorio de datos)
- `auditoria_muestra_desagregado.xlsx`: una fila por empresa, código regional, rango del código regional a lo largo del panel, faltantes de región, tratamiento y fuente, años completos y criterios de exclusión. Contrastar los códigos de región con el padrón de Sunass y los códigos de empresa con sus nombres; justificar las exclusiones manuales (8, 9, 29 y 47). La falta de información de tratamiento o fuente se identifica sin modificar silenciosamente el tratamiento original.
- `robustez_desagregado.xlsx`: regularidad por empresa-año y resumen, inferencia convencional del SUR y sensibilidad a precios. No interpretar la ausencia de una fila como resultado nulo: revisar el log.
- `robustez_desagregado.log`: advertencias de las estimaciones y exportaciones.

## Interpretación
- Regularidad: monotonicidad respecto del producto y precios, concavidad local en precios (matriz Gamma + ss' - diag(s)), y cumplimiento conjunto. Las participaciones se predicen con la función estimada; la homogeneidad y simetría se imponen en el modelo.
- Sensibilidad: reestimación sin SEDAPAL y sin presión, con los precios externos de la especificación principal. Inferencia SUR convencional; no ajustada por dependencia intraempresa.
- Precio del resto de insumos: IPM nacional anual relativo al IPC; no depende del volumen producido. Ambos índices con base 2013=1. No representa un precio específico de cada prestador.

## Información que debe recuperarse de la construcción de data_ep.dta
1. Fuente y año base de los deflactores de costos y salarios (si se aplicaron), tratamiento de los activos contables y naturaleza del WACC (nominal o real).
2. Fuente geográfica y año de referencia del casco urbano, forma de agregación de localidades, variación temporal de la cobertura y del área. No se ha supuesto una fuente ni un año.
3. Diccionario regional y correspondencia de códigos con el padrón; no se han invertido etiquetas sin verificar.
4. Motivo documentado de exclusión de cada empresa, faltantes y valores atípicos. La selección de referencia no se ha alterado.
5. Variables de longitud de red y localidades, si están en la base, para construir alternativas territoriales con definición y unidades comprobadas.

Actualizar la inferencia, resumen y conclusiones solo después de revisar las nuevas estimaciones; no se han generado cifras nuevas sin ejecutar Stata.


## Migración a tres insumos

- Fuente IPM: copia exacta de `Data/IPM_nacional_con_serie_anual.xlsx` de Descomposicion_rentabilidad (hoja IPM_anual). Se contrasta el índice rebasado con la serie anual utilizada en ese paper.
- `Data/indices_precios_2013_2024.csv` contiene la serie de IPC y el IPM de referencia exportados por el paper de rentabilidad. `Data/ingreso_enaho_rentabilidad.csv` conserva el ingreso nominal mensual por empresa-año de sus auxiliares, sin modificar el WACC de la base de escala.
- Ejecutar EE_desagregado.do desde la raíz del repositorio. Se mantiene el criterio de selección balanceada y las exclusiones manuales vigentes. Los costos financieros faltantes no se recuperan de versiones antiguas. Los resultados del modelo anterior permanecen en el historial; el marcador Tablas/resultados_tres_insumos.tex se crea solo después de exportar los resultados principales nuevos.
- La regresión y los archivos de resultados requieren Stata; la interpretación de resultados del manuscrito deberá completarse después de reestimar. EE_agrupado.do corresponde a la especificación histórica y no debe emplearse para exportar los resultados del manuscrito actualizado.

## Base de costos operativos totales

- La especificación utiliza exclusivamente los COT observados; no se recuperan valores faltantes de la base histórica. Se deducen el gasto de personal y la depreciación para determinar el costo residual de los demás insumos. La suma de los tres costos es (COT + WACC real × activo fijo neto) / IPC. Las provisiones permanecen en el costo residual. Se requiere verificar la composición y el perímetro contable de las partidas de cada empresa.
- Volver a ejecutar el dofile principal antes de interpretar los resultados. Se desactiva el marcador de la estimación previa hasta que se regeneren las tablas y figuras.
