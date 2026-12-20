*===================================================================
* INICIALIZACIÓN Y CONFIGURACIÓN DE PANEL DE DATOS
*===================================================================

clear all
cd "H:\Mi unidad\Investigaciones\Eficiencia Saneamiento\estimación"

* Carga de datos
use data_ep, clear

* Mantener datos posteriores a 2012
keep if year > 2012   // Se excluyen observaciones antes de 2013

* Definir estructura de panel
gen id = codep        // Identificador único por empresa
xtset id year         // Configura el panel: empresa en el tiempo

*===================================================================
* DEFINICIÓN DE VARIABLES PRINCIPALES
*===================================================================

*-----------------------------
* Output
*-----------------------------
gen y1 = vp
label variable y1 "Volumen producido (mill. de m³)"

*-----------------------------
* Insumos y precios
*-----------------------------

* Insumo 1: Trabajo
gen x1 = gpe/ing
gen w1 = ing
label variable w1 "Costo del trabajo (S/ trabajador-mes)"

* Insumo 2: Capital físico
gen x2 = afijo
gen w2 = (dep + wacc * afijo) / afijo
label variable w2 "Costo del capital (S/ año)"

* Insumo 3: Resto de insumos
gen x3 = vp
gen w3 = (cot - gpe - dep) / vp
label variable w3 "Costo del resto de insumos (S/ m³)"

*------------------------------
* Costo total (anualizado)
*------------------------------

gen cto = x1*w1 + x2*w2 + x3*w3
label variable cto "Costo total anual"

*------------------------------
* Cuotas de costos
*------------------------------

gen S1 = (x1 * w1 ) / cto
label variable S1 "Cuota del trabajo (%)"

gen S2 = (x2 * w2) / cto
label variable S2 "Cuota del capital (%)"

gen S3 = (x3 * w3) / cto
label variable S3 "Cuota del resto de insumos (%)"

*===================================================================
* VARIABLES AMBIENTALES
*===================================================================

*-----------------------------
* Variables continuas
*-----------------------------

* Conexiones en miles
gen z1 = conex                 
label variable z1 "Conexiones en miles"

* Área servida
gen z2 = area_km2                          
label variable z2 "Área del servicio (km²)"

* Micromedición (proporción)
gen z3 = micro                      
replace z3 = 0.0001 if z3 == 0    // Evitar log(0) más adelante
label variable z3 "Micromedición (proporción)"

* Continuidad del servicio
gen z4 = cont
label variable z4 "Continuidad (horas/día)"

* Presion
gen z5 = cnf
label variable z5 "Presion "

* agua no facturada
gen z6 = cnf
label variable z6 "Agua No Facturada (%)"

*===================================================================
* VARIABLES DUMMIES
*===================================================================

*-----------------------------
* Tratamiento de aguas residuales
*-----------------------------
replace tar = 0 if tar == .   // Imputación conservadora
gen dummy_tar_gt_0 = (tar > 0)
label variable dummy_tar_gt_0 "Dummy si hay planta de tratamiento"

gen dummy_tar_gt_60 = (tar > 60)
label variable dummy_tar_gt_60 "Dummy si % tratamiento > 60%"

*-----------------------------
* Fuente de agua
*-----------------------------
gen d_sup = (agua_sub <= 5)
label variable d_sup "Dummy si la fuente es mayoritariamente superficial"

gen d_sub = (agua_sub >= 95)
label variable d_sub "Dummy si la fuente es mayoritariamente subterránea"

*-----------------------------
* Ubicación geográfica
*-----------------------------
gen region_costa = (region == 1)
label variable region_costa "Dummy Región costa"

gen region_sierra = (region == 2)
label variable region_sierra "Dummy Región sierra"

gen region_selva = (region == 3)
label variable region_selva "Dummy Región selva"

*-----------------------------
* Dummies por año
*-----------------------------
tabulate year, generate(year_dummy)

*------------------------------
* Generación de la tendencia temporal centrada
*------------------------------

* Paso 1: Obtener el primer año del panel
summarize year, meanonly
local min_year = r(min)

* Paso 2: Crear contador temporal (t0 = 1 para el primer año)
gen t0 = year - `min_year' + 1
label variable t0 "Año desde el inicio del panel"

* Paso 3: Centrar la tendencia en su mediana
summarize t0, detail
local median_t = r(p50)

gen t = t0 - `median_t'
label variable t "Tendencia temporal centrada"

* Paso 4: Cuadrado de la tendencia temporal (con coeficiente 0.5)
gen t2 = 0.5 * (t^2)
label variable t2 "0.5 × Tendencia temporal al cuadrado"

*===================================================================
* VERIFICACIÓN Y FILTRADO DE IDs CON DATOS COMPLETOS (2013–2023)
*===================================================================

* Paso 1: Verifica si hay valores perdidos en las variables clave
egen complete_obs = rowmiss(y1 x1 w1 x2 w2 x3 w3 ///
                            z1 z2 z3 z4 z5 z6 ///
                            dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub)

gen datos_completos = (complete_obs == 0)
label variable datos_completos "Observación con datos completos (0 = incompleta, 1 = completa)"

* Paso 2: Contar años completos por empresa
bysort id (year): egen count_complete_years = total(datos_completos)
label variable count_complete_years "Años con datos completos por empresa"

* Paso 3: Marcar empresas con 11 años completos
gen datos_completos_periodo = (count_complete_years == 11)
label variable datos_completos_periodo "Empresa con datos completos todo el período"

* Paso 4: Contar empresas completas
egen num_obs_completas = total(datos_completos_periodo)
gen num_ids_completos = num_obs_completas / 11  // Cada empresa debe tener 11 observaciones
di "El número de IDs con datos completos es: `=num_ids_completos'"

* Paso 5: Filtrar empresas con datos completos y excluir outliers
keep if datos_completos_periodo == 1 & !inlist(codep, 8, 9, 29, 47, 48,25) // 2,10,20,21,23,29,41,45,48 importante

*===================================================================
* TRANSFORMACIÓN DE VARIABLES
*===================================================================

*------------------------------
* Costo total normalizado
*------------------------------
gen ln_C_norm = ln(cto / w3)  // Costo total normalizado respecto al insumo numeraire

*------------------------------
* Precios relativos (solo p1, p2, p3)
*------------------------------
gen p1 = w1 / w3
gen p2 = w2 / w3
gen p3 = w3 / w3

*------------------------------
* Logaritmos, normalización y términos cuadráticos
*------------------------------
local basevars y1 p1 p2 z1 z2 z3 z4 z5 z6

foreach var of local basevars {
    gen ln_`var' = ln(`var')
    
    quietly summarize ln_`var', detail
    gen ln_`var'_norm = ln_`var' - r(p50)
    
    gen ln_`var'_norm_2 = 0.5 * ln_`var'_norm^2
}

*------------------------------
* Interacciones: Output × Precios
*------------------------------
foreach p in ln_p1_norm ln_p2_norm {
    gen ln_y1_norm_`p' = ln_y1_norm * `p'
}

*------------------------------
* Interacciones: Precios × Precios (sin repetición)
*------------------------------
gen ln_p1_norm_ln_p2_norm = ln_p1_norm * ln_p2_norm

*------------------------------
* Interacciones: Output × Variables ambientales
*------------------------------
foreach z in ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm {
    gen ln_y1_norm_`z' = ln_y1_norm * `z'
}

*------------------------------
* Interacciones: Precios × Variables ambientales
*------------------------------
foreach p in ln_p1_norm ln_p2_norm  {
    foreach z in ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm {
        gen `p'_`z' = `p' * `z'
    }
}

*------------------------------
* Interacciones: Ambientales × Ambientales (únicas combinaciones)
*------------------------------
local zvars ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm
foreach i in 1 2 3 4 5 6 {
    local zi : word `i' of `zvars'
    forvalues j = `=`i'+1'/6 {
        local zj : word `j' of `zvars'
        gen `zi'_`zj' = `zi' * `zj'
    }
}

*------------------------------
* Interacciones: Tendencia × Variables normalizadas
*------------------------------
local norm_vars ln_y1_norm ln_p1_norm ln_p2_norm  ///
               ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm

foreach var of local norm_vars {
    gen `var'_t = `var' * t
}
*===================================================================
* ESTIMACIÓN DEL MODELO TRANSLOG CON SISTEMA SUR
*===================================================================

* Variables ambientales activas
local zvars z1 z2 z3 z4 z5

* Variables z con interacción temporal
local z_time z1 z2

* Inicializar listas
local lineales    "ln_y1_norm ln_p1_norm ln_p2_norm"
local cuadraticos "ln_y1_norm_2 ln_p1_norm_2 ln_p2_norm_2"
local y_p         "ln_y1_norm_ln_p1_norm ln_y1_norm_ln_p2_norm"
local p_p         "ln_p1_norm_ln_p2_norm"
local y_z         ""
local p_z         ""
local z_z         ""
local cuotas      "ln_p1_norm ln_p2_norm ln_y1_norm t"
local tiempo      "t t2 ln_y1_norm_t ln_p1_norm_t ln_p2_norm_t"
local dummies     "dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub region_sierra region_selva"

* Construcción automática
foreach z of local zvars {
    local lineales `lineales' ln_`z'_norm
    local cuadraticos `cuadraticos' ln_`z'_norm_2
    local y_z `y_z' ln_y1_norm_ln_`z'_norm
    local p_z `p_z' ln_p1_norm_ln_`z'_norm ln_p2_norm_ln_`z'_norm
    local cuotas `cuotas' ln_`z'_norm
}

foreach z of local z_time {
    local tiempo `tiempo' ln_`z'_norm_t
}

local n : word count `zvars'
forvalues i = 1/`=`n'-1' {
    local zi : word `i' of `zvars'
    forvalues j = `=`i'+1'/`n' {
        local zj : word `j' of `zvars'
        local z_z `z_z' ln_`zi'_norm_ln_`zj'_norm
    }
}
*===============================================================
* RESTRICCIONES DE CONSISTENCIA COSTO-SHARES
*===============================================================

capture constraint drop _all
local c = 1

*---------------------------
* Restricciones para S1
*---------------------------
constraint `c' _b[S1:_cons]      = _b[ln_C_norm:ln_p1_norm]
local ++c

constraint `c' _b[S1:ln_p1_norm] = _b[ln_C_norm:ln_p1_norm_2]
local ++c

constraint `c' _b[S1:ln_p2_norm] = _b[ln_C_norm:ln_p1_norm_ln_p2_norm]
local ++c

constraint `c' _b[S1:ln_y1_norm] = _b[ln_C_norm:ln_y1_norm_ln_p1_norm]
local ++c

foreach z of local zvars {
    constraint `c' _b[S1:ln_`z'_norm] = _b[ln_C_norm:ln_p1_norm_ln_`z'_norm]
    local ++c
}

constraint `c' _b[S1:t] = _b[ln_C_norm:ln_p1_norm_t]
local ++c

*---------------------------
* Restricciones para S2
*---------------------------
constraint `c' _b[S2:_cons]      = _b[ln_C_norm:ln_p2_norm]
local ++c

constraint `c' _b[S2:ln_p1_norm] = _b[ln_C_norm:ln_p1_norm_ln_p2_norm]
local ++c

constraint `c' _b[S2:ln_p2_norm] = _b[ln_C_norm:ln_p2_norm_2]
local ++c

constraint `c' _b[S2:ln_y1_norm] = _b[ln_C_norm:ln_y1_norm_ln_p2_norm]
local ++c

foreach z of local zvars {
    constraint `c' _b[S2:ln_`z'_norm] = _b[ln_C_norm:ln_p2_norm_ln_`z'_norm]
    local ++c
}

constraint `c' _b[S2:t] = _b[ln_C_norm:ln_p2_norm_t]
local ++c

local nconstraints = `c' - 1
display "Número de restricciones creadas: `nconstraints'"
constraint dir
*===============================================================
* ESTIMACIÓN
*===============================================================

sureg ///
    (ln_C_norm = `lineales' `cuadraticos' `y_p' `p_p' `y_z' `p_z' `z_z' `dummies' `tiempo') ///
    (S1 = `cuotas') ///
    (S2 = `cuotas'), ///
    const(1/`nconstraints') corr isure small dfk

* Guardamos el modelo estimado
estimates store modelo_sur
esttab modelo_sur using "resultados_sur.csv", ///
keep(ln_C_norm:) not label replace ///
star(* 0.10 ** 0.05 *** 0.01)
*---------------------------------------------------
* Cálculo de economías de densidad de producción,
* densidad de clientes y economías de escala
*---------------------------------------------------
* Restaurar resultados antes de estos cálculos
estimates restore modelo_sur

*===============================================================*
* Elasticidades de sustitución de Morishima y elasticidades
* precio de demanda condicionada de insumos
* Con errores estándar por método delta
*
* Insumos:
* 1 = Trabajo
* 2 = Capital físico
* 3 = Resto de insumos
*
* Evaluadas en la mediana muestral:
* como las variables están normalizadas en torno a la mediana,
* las cuotas relevantes son los interceptos de S1 y S2.
*===============================================================*

estimates restore modelo_sur

*---------------------------------------------------------------*
* 1. Definir cuotas de costo evaluadas en la mediana
*---------------------------------------------------------------*

local s1 "_b[S1:_cons]"
local s2 "_b[S2:_cons]"
local s3 "(1 - _b[S1:_cons] - _b[S2:_cons])"

*---------------------------------------------------------------*
* 2. Definir parámetros gamma de la matriz de precios
*---------------------------------------------------------------*

local g11 "_b[ln_C_norm:ln_p1_norm_2]"
local g22 "_b[ln_C_norm:ln_p2_norm_2]"
local g12 "_b[ln_C_norm:ln_p1_norm_ln_p2_norm]"

* Por homogeneidad:
local g13 "(-`g11' - `g12')"
local g23 "(-`g12' - `g22')"
local g33 "(`g11' + 2*`g12' + `g22')"

*===============================================================*
* A. Elasticidades-precio de demanda condicionada de insumos
*
* eta_ij = d ln x_i / d ln w_j
*
* Para i = j:
* eta_ii = gamma_ii / S_i + S_i - 1
*
* Para i != j:
* eta_ij = gamma_ij / S_i + S_j
*===============================================================*

nlcom ///
(eta_11: `g11'/`s1' + `s1' - 1) ///
(eta_12: `g12'/`s1' + `s2') ///
(eta_13: `g13'/`s1' + `s3') ///
(eta_21: `g12'/`s2' + `s1') ///
(eta_22: `g22'/`s2' + `s2' - 1) ///
(eta_23: `g23'/`s2' + `s3') ///
(eta_31: `g13'/`s3' + `s1') ///
(eta_32: `g23'/`s3' + `s2') ///
(eta_33: `g33'/`s3' + `s3' - 1)

*===============================================================*
* B. Elasticidades de sustitución de Morishima
*
* M_ij = eta_ij - eta_jj
*
* Interpretación:
* M_12: cambio en ln(x1/x2) ante aumento de w2
* M_21: cambio en ln(x2/x1) ante aumento de w1
* etc.
*===============================================================*

nlcom ///
(M_12: (`g12'/`s1' + `s2') - (`g22'/`s2' + `s2' - 1)) ///
(M_21: (`g12'/`s2' + `s1') - (`g11'/`s1' + `s1' - 1)) ///
(M_13: (`g13'/`s1' + `s3') - (`g33'/`s3' + `s3' - 1)) ///
(M_31: (`g13'/`s3' + `s1') - (`g11'/`s1' + `s1' - 1)) ///
(M_23: (`g23'/`s2' + `s3') - (`g33'/`s3' + `s3' - 1)) ///
(M_32: (`g23'/`s3' + `s2') - (`g22'/`s2' + `s2' - 1))

*---------------------------------------------------*
* 5. Elasticidad del costo respecto al producto
*    eps_y = d ln C / d ln y
*---------------------------------------------------*

estimates restore modelo_sur

capture drop elas_costo_y
gen elas_costo_y = ///
      _b[ln_C_norm:ln_y1_norm] ///
    + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm ///
    + _b[ln_C_norm:ln_y1_norm_t] * t

label variable elas_costo_y "Elasticidad del costo respecto al volumen producido"
summarize elas_costo_y, detail

*---------------------------------------------------*
* 6. Economías de densidad de producción (EPD)
*    EPD = 1 / eps_y
*---------------------------------------------------*
capture drop EPD
gen EPD = .
replace EPD = 1 / elas_costo_y if elas_costo_y > 0

label variable EPD "Economias de densidad de produccion"
summarize EPD, detail

*---------------------------------------------------*
* 7. Elasticidad del costo respecto a conexiones
*    eps_cl = d ln C / d ln conexiones
*---------------------------------------------------*
capture drop elas_costo_conex
gen elas_costo_conex = ///
      _b[ln_C_norm:ln_z1_norm] ///
    + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm ///
    + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm ///
    + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm ///
    + _b[ln_C_norm:ln_z1_norm_t] * t

label variable elas_costo_conex "Elasticidad del costo respecto a conexiones"
summarize elas_costo_conex, detail

*---------------------------------------------------*
* 8. Economías de densidad de clientes (ECD)
*    ECD = 1 / (eps_y + eps_cl)
*---------------------------------------------------*
capture drop suma_elast_ECD ECD
gen suma_elast_ECD = elas_costo_y + elas_costo_conex

gen ECD = .
replace ECD = 1 / suma_elast_ECD if suma_elast_ECD > 0

label variable ECD "Economias de densidad de clientes"
summarize ECD, detail

*---------------------------------------------------*
* 9. Elasticidad del costo respecto al área servida
*    eps_area = d ln C / d ln area
*---------------------------------------------------*
capture drop elas_costo_area
gen elas_costo_area = ///
      _b[ln_C_norm:ln_z2_norm] ///
    + _b[ln_C_norm:ln_z2_norm_2] * ln_z2_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_y1_norm ///
    + _b[ln_C_norm:ln_p1_norm_ln_z2_norm] * ln_p1_norm ///
    + _b[ln_C_norm:ln_p2_norm_ln_z2_norm] * ln_p2_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z1_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * ln_z3_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * ln_z4_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * ln_z5_norm ///
    + _b[ln_C_norm:ln_z2_norm_t] * t

label variable elas_costo_area "Elasticidad del costo respecto al area servida"
summarize elas_costo_area, detail


*---------------------------------------------------*
* 10. Economías de escala / tamaño (ES)
*     ES = 1 / (eps_y + eps_cl + eps_area)
*---------------------------------------------------*
capture drop suma_elast_ES ES
gen suma_elast_ES = elas_costo_y + elas_costo_conex + elas_costo_area

gen ES = .
replace ES = 1 / suma_elast_ES if suma_elast_ES > 0

label variable ES "Economias de escala"
summarize ES, detail

*---------------------------------------------------*
* 11. Resumen final
*---------------------------------------------------*
summarize EPD ECD ES, detail

preserve
collapse ///
    (count) N=EPD ///
    (p50)  EPD_mediana=EPD ///
           ECD_mediana=ECD ///
           ES_mediana=ES, by(year)

list, sep(0)
restore

preserve
collapse ///
    (p25) ES_p25=ES ///
    (p50) ES_p50=ES ///
    (p75) ES_p75=ES, by(year)

list, sep(0)
restore

*---------------------------------------------------*
* 12. Chequeos de regularidad
*---------------------------------------------------*
count if elas_costo_y <= 0
count if suma_elast_ECD <= 0
count if suma_elast_ES <= 0

*---------------------------------------------------*
* 10. Progreso tecnologico
*---------------------------------------------------*
estimates restore modelo_sur

capture drop TC T1 T2 T3

* Cambio tecnológico total
gen TC = - ( ///
    _b[ln_C_norm:t] ///
  + _b[ln_C_norm:t2] * t ///
  + _b[ln_C_norm:ln_y1_norm_t] * ln_y1_norm ///
  + _b[ln_C_norm:ln_p1_norm_t] * ln_p1_norm ///
  + _b[ln_C_norm:ln_p2_norm_t] * ln_p2_norm ///
  + _b[ln_C_norm:ln_z1_norm_t] * ln_z1_norm ///
  + _b[ln_C_norm:ln_z2_norm_t] * ln_z2_norm ///
)

* Componente neutral
gen T1 = - ( ///
    _b[ln_C_norm:t] ///
  + _b[ln_C_norm:t2] * t ///
)

* Componente no neutral (sesgado hacia insumos)
gen T2 = - ( ///
    _b[ln_C_norm:ln_p1_norm_t] * ln_p1_norm ///
  + _b[ln_C_norm:ln_p2_norm_t] * ln_p2_norm ///
)

* Componente asociado al volumen, conexiones y área de servicio
gen T3 = - ( ///
    _b[ln_C_norm:ln_y1_norm_t] * ln_y1_norm ///
  + _b[ln_C_norm:ln_z1_norm_t] * ln_z1_norm ///
  + _b[ln_C_norm:ln_z2_norm_t] * ln_z2_norm ///
)

label variable TC "Índice de cambio tecnológico"
label variable T1 "Cambio tecnológico neutral"
label variable T2 "Cambio tecnológico no neutral"
label variable T3 "Efecto tecnológico sobre escala y estructura"

preserve
collapse (mean) TC T1 T2 T3, by(year)
format TC T1 T2 T3 %9.5f
list year TC T1 T2 T3, noobs sep(0)
restore

*---------------------------------------------------*
* Cálculo de y, z1 y z2 óptimos
*---------------------------------------------------*

* Restaurar resultados del modelo
estimates restore modelo_sur

*---------------------------------------------------*
* Punto de referencia
* Como las variables están normalizadas respecto a su mediana,
* el punto de evaluación de las variables normalizadas es 0
*---------------------------------------------------*
scalar m_p1 = 0
scalar m_p2 = 0
scalar m_z3 = 0
scalar m_z4 = 0
scalar m_z5 = 0
scalar m_t  = 0

*---------------------------------------------------*
* Limpiar resultados previos
*---------------------------------------------------*
capture scalar drop b_y1y1 b_y1z1 b_y1z2 a_y1
capture scalar drop b_z1y1 b_z1z1 b_z1z2 a_z1
capture scalar drop b_z2y1 b_z2z1 b_z2z2 a_z2
capture scalar drop detA
capture scalar drop ln_y1_norm_star ln_z1_norm_star ln_z2_norm_star
capture scalar drop ln_y1_star ln_z1_star ln_z2_star
capture scalar drop y1_star z1_star z2_star
capture matrix drop A
capture matrix drop B
capture matrix drop X

*---------------------------------------------------*
* Coeficientes del sistema
*---------------------------------------------------*

*-----------------------------*
* Ecuación respecto a y
* d ln C / d ln y = 1
*-----------------------------*
scalar b_y1y1 = _b[ln_C_norm:ln_y1_norm_2]
scalar b_y1z1 = _b[ln_C_norm:ln_y1_norm_ln_z1_norm]
scalar b_y1z2 = _b[ln_C_norm:ln_y1_norm_ln_z2_norm]

scalar a_y1 = _b[ln_C_norm:ln_y1_norm] ///
            + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * m_p1 ///
            + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * m_p2 ///
            + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * m_z3 ///
            + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * m_z4 ///
            + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * m_z5 ///
            + _b[ln_C_norm:ln_y1_norm_t] * m_t

*-----------------------------*
* Ecuación respecto a z1
* d ln C / d ln z1 = 0
*-----------------------------*
scalar b_z1y1 = _b[ln_C_norm:ln_y1_norm_ln_z1_norm]
scalar b_z1z1 = _b[ln_C_norm:ln_z1_norm_2]
scalar b_z1z2 = _b[ln_C_norm:ln_z1_norm_ln_z2_norm]

scalar a_z1 = _b[ln_C_norm:ln_z1_norm] ///
            + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * m_p1 ///
            + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * m_p2 ///
            + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * m_z3 ///
            + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * m_z4 ///
            + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * m_z5 ///
            + _b[ln_C_norm:ln_z1_norm_t] * m_t

*-----------------------------*
* Ecuación respecto a z2
* d ln C / d ln z2 = 0
*-----------------------------*
scalar b_z2y1 = _b[ln_C_norm:ln_y1_norm_ln_z2_norm]
scalar b_z2z1 = _b[ln_C_norm:ln_z1_norm_ln_z2_norm]
scalar b_z2z2 = _b[ln_C_norm:ln_z2_norm_2]

scalar a_z2 = _b[ln_C_norm:ln_z2_norm] ///
            + _b[ln_C_norm:ln_p1_norm_ln_z2_norm] * m_p1 ///
            + _b[ln_C_norm:ln_p2_norm_ln_z2_norm] * m_p2 ///
            + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * m_z3 ///
            + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * m_z4 ///
            + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * m_z5 ///
            + _b[ln_C_norm:ln_z2_norm_t] * m_t

*---------------------------------------------------*
* Sistema lineal A * X = B
*---------------------------------------------------*
matrix A = (b_y1y1, b_y1z1, b_y1z2 \ ///
            b_z1y1, b_z1z1, b_z1z2 \ ///
            b_z2y1, b_z2z1, b_z2z2)

matrix B = (1 - a_y1 \ ///
            -a_z1    \ ///
            -a_z2)

scalar detA = det(A)
display "Determinante de A = " detA

matrix list A
matrix list B

* Resolver sistema lineal de forma numéricamente más estable
matrix X = inv(A) * B
matrix list X

*---------------------------------------------------*
* Soluciones en variables normalizadas
*---------------------------------------------------*
scalar ln_y1_norm_star = X[1,1]
scalar ln_z1_norm_star = X[2,1]
scalar ln_z2_norm_star = X[3,1]

display "ln_y1_norm_star = " ln_y1_norm_star
display "ln_z1_norm_star = " ln_z1_norm_star
display "ln_z2_norm_star = " ln_z2_norm_star

*---------------------------------------------------*
* Volver a niveles originales
* ln_var = ln_var_norm + mediana(ln_var)
*---------------------------------------------------*
quietly summarize ln_y1, detail
local med_ln_y1 = r(p50)

quietly summarize ln_z1, detail
local med_ln_z1 = r(p50)

quietly summarize ln_z2, detail
local med_ln_z2 = r(p50)

scalar ln_y1_star = ln_y1_norm_star + `med_ln_y1'
scalar ln_z1_star = ln_z1_norm_star + `med_ln_z1'
scalar ln_z2_star = ln_z2_norm_star + `med_ln_z2'

scalar y1_star = exp(ln_y1_star)
scalar z1_star = exp(ln_z1_star)
scalar z2_star = exp(ln_z2_star)

display "Volumen optimo (y1*): " y1_star
display "Conexiones optimas (z1*): " z1_star
display "Area optima (z2*): " z2_star

*---------------------------------------------------*
* Comparación con la muestra observada
*---------------------------------------------------*
summarize y1 z1 z2, detail

*===================================================================
* RESUMEN ESTADÍSTICO DE LAS VARIABLES (2013–2023)
*===================================================================

edit year id cto y1 w1 w2 w3 z1 z2 z3 z4 z5 region_sierra region_selva dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub S1 S2 S3 ln_y1_norm ln_p1_norm ln_p2_norm ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm t EPD
asdoc tabstat cto y1 w1 w2 w3 z1 z2 z3 z4 z5 region_sierra region_selva dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub S1 S2 S3, ///
    label stat(N p50 mean sd min max) using summary.doc, replace
