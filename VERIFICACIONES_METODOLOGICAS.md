# Verificaciones metodológicas pendientes y pruebas de sensibilidad

Ejecutar `EE_desagregado.do` con la base original y sincronizar el repositorio únicamente después de revisar los archivos generados. La especificación de referencia y su exportación LaTeX no se sustituyen por resultados de sensibilidad.

## Archivos de diagnóstico (directorio de datos)
- `auditoria_muestra_desagregado.xlsx`: una fila por empresa, código regional, rango del código regional a lo largo del panel, faltantes de región, tratamiento y fuente, años completos y criterios de exclusión. Contrastar los códigos de región con el padrón de Sunass y los códigos de empresa con sus nombres; justificar las exclusiones manuales (8, 9, 29 y 47). La falta de información de tratamiento o fuente se identifica sin modificar silenciosamente el tratamiento original.
- `robustez_desagregado.xlsx`: regularidad por empresa-año y resumen, inferencia agrupada (si la versión de Stata admite esta opción) o bootstrap por empresa (499 réplicas por defecto), y sensibilidad a precios. No interpretar la ausencia de una fila como resultado nulo: revisar el log.
- `robustez_desagregado.log`: advertencias de las estimaciones y exportaciones.

## Interpretación
- Regularidad: monotonicidad respecto del producto y precios, concavidad local en precios (matriz Gamma + ss' - diag(s)), y cumplimiento conjunto. Las participaciones se predicen con la función estimada; la homogeneidad y simetría se imponen en el modelo.
- Sensibilidad: el volumen facturado se aproxima como vp*(1-cnf/100), suponiendo que cnf mide el porcentaje de agua no facturada sobre producción; verificar la identidad con la serie de volumen facturado si está disponible. Precios rezagados y promedio región-año excluyendo la empresa son pruebas descriptivas, no instrumentos. La comparación con la reestimación base en muestra común permite distinguir cambios por composición muestral de los asociados al precio. La inferencia de los escenarios de precios usa la covarianza convencional; la fila agrupada o bootstrap se refiere a los precios de referencia.
- La base contiene gastos unitarios por volumen, no precios observados directamente. Se requiere explorar índices externos o cantidades físicas de los insumos para evaluar la identificación con mayor rigor.

## Información que debe recuperarse de la construcción de data_ep.dta
1. Fuente y año base de los deflactores de costos y salarios (si se aplicaron), tratamiento de los activos contables y naturaleza del WACC (nominal o real).
2. Fuente geográfica y año de referencia del casco urbano, forma de agregación de localidades, variación temporal de la cobertura y del área. No se ha supuesto una fuente ni un año.
3. Diccionario regional y correspondencia de códigos con el padrón; no se han invertido etiquetas sin verificar.
4. Motivo documentado de exclusión de cada empresa, faltantes y valores atípicos. La selección de referencia no se ha alterado.
5. Variables de longitud de red y localidades, si están en la base, para construir alternativas territoriales con definición y unidades comprobadas.

Actualizar la inferencia, resumen y conclusiones solo después de revisar las nuevas estimaciones; no se han generado cifras nuevas sin ejecutar Stata.
