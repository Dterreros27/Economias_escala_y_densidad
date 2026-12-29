*===================================================================
* MODELO DESAGREGADO: CUATRO INSUMOS
* INICIALIZACIÓN Y CONFIGURACIÓN DE PANEL DE DATOS
*===================================================================

clear all

* Localizar el repositorio antes de cambiar al directorio de datos.
* Permite ejecutar directamente desde el editor de do-files (sin argumentos).
* Una ruta explícita o la global repo tienen prioridad sobre la búsqueda.
args repo_root
if "`repo_root'" == "" local repo_root "$repo"

if "`repo_root'" == "" {
    local userhome : env USERPROFILE
    local onedrive : env OneDrive
    local nombre_repo "Economias_escala_y_densidad"
    foreach candidato in "`c(pwd)'" ///
        "`userhome'/Documents/GitHub/`nombre_repo'" ///
        "`userhome'/Documentos/GitHub/`nombre_repo'" ///
        "`onedrive'/Documents/GitHub/`nombre_repo'" ///
        "`onedrive'/Documentos/GitHub/`nombre_repo'" {
        capture confirm file "`candidato'/Exportar_LaTeX.do"
        if _rc == 0 {
            capture confirm file "`candidato'/Tablas/economias.tex"
            if _rc == 0 {
                local repo_root "`candidato'"
                continue, break
            }
        }
    }
}

* Validar el destino antes de iniciar la estimación.
if "`repo_root'" == "" {
    display as error "No se localizó el repositorio de GitHub."
    display as error "Defina la global repo con la ruta de la carpeta del repositorio y vuelva a ejecutar."
    exit 601
}
capture confirm file "`repo_root'/Exportar_LaTeX.do"
if _rc {
    display as error "No se encontró Exportar_LaTeX.do en: `repo_root'"
    exit 601
}
capture confirm file "`repo_root'/Tablas/economias.tex"
if _rc {
    display as error "No se encontró la carpeta de tablas del paper en: `repo_root'"
    exit 601
}
global repo "`repo_root'"
display as text "Repositorio de GitHub: `repo_root'"

cd "`repo_root'/Data"

* Panel 2013–2024: Excel consolidado v7 e ingresos observados.
* El panel auxiliar conserva variables territoriales y datos históricos
* ya procesados; los registros de 2024 se crean sin arrastrar costos.
local excel "`repo_root'/Data/Consolidado_agua_2024_financieros_v7.xlsx"
local ingresos "`repo_root'/Data/Ingreso.xlsx"
local anio_ini 2013
local anio_fin 2024
local n_anios = `anio_fin' - `anio_ini' + 1
confirm file "`excel'"
confirm file "`ingresos'"
confirm file "data_ep.dta"
display as text "Consolidado utilizado: `excel'"
tempfile ee_base ee_excel ee_hoja ee_2024 ee_ingreso

* Leer la nueva columna de ingreso mensual INEI, sin extrapolar.
import excel using "`ingresos'", sheet("SIECYSC-INEI") ///
    cellrange(A4:W29) firstrow clear
capture confirm variable Y2024
if _rc {
    display as error "Ingreso.xlsx no tiene la columna Y2024. Actualice el archivo."
    exit 111
}
keep coddep Y2024
capture confirm numeric variable coddep
if _rc destring coddep, replace
capture confirm numeric variable Y2024
if _rc destring Y2024, replace
rename Y2024 ee_ing2024
gen int year = 2024
isid coddep year
assert !missing(ee_ing2024) & ee_ing2024 > 0
save `ee_ingreso'

* Construir la fila 2024 de cada EP a partir de su identificación
* territorial de 2023 (no se copian valores económicos ni operativos).
use "data_ep.dta", clear
isid codep year
keep if inrange(year, 2007, 2023)
preserve
keep if year == 2023
keep codep coddep coddep2 Departamento Siglas Region region
isid codep
gen int year = 2024
save `ee_2024'
restore
append using `ee_2024'
isid codep year
save `ee_base'

* Importar todas las series disponibles en unidades originales (2007–2024).
* Se exceptúa WACC: la serie de expectativas se toma de area_ep.dta.
* Para cnf y agua_sub se conserva la interpolación interna del modelo
* anterior, sin extrapolar extremos ni imputar partidas financieras de 2024.
local revisadas reclamo cobertura cnf moro long_ra long_rs vf vp iop ///
    importe tarifa conex conex_act cot co_adj rt vrar vtar cen cen_vf ///
    gpe gpe_vf presion cont tar afijo dep dep_am rotura atoro micro ///
    Labor Labor_p ptercero tercero agua_sub
local primera 1
foreach v of local revisadas {
    import excel using "`excel'", sheet("`v'") ///
        cellrange(A2:T52) firstrow allstring clear
    keep Codigo Y*
    destring Codigo, replace
    rename Codigo codep
    isid codep
    foreach col of varlist Y* {
        quietly destring `col', replace force
    }
    reshape long Y, i(codep) j(year)
    rename Y nuevo_`v'
    if inlist("`v'", "cnf", "agua_sub") {
        bysort codep (year): ipolate nuevo_`v' year, gen(ee_interp)
        gen byte ee_interp_`v' = missing(nuevo_`v') & !missing(ee_interp)
        replace nuevo_`v' = ee_interp if ee_interp_`v'
        drop ee_interp
    }
    keep if inrange(year, 2007, `anio_fin')
    isid codep year
    if `primera' {
        save `ee_excel', replace
        local primera 0
    }
    else {
        save `ee_hoja', replace
        use `ee_excel', clear
        merge 1:1 codep year using `ee_hoja', assert(match) nogenerate
        save `ee_excel', replace
    }
}

* Conservar datos históricos auxiliares cuando falta el dato nuevo.
* Las partidas sin dato en Excel en 2024 siguen como valores perdidos.
use `ee_base', clear
merge 1:1 codep year using `ee_excel', assert(match) nogenerate

* Mantener las unidades del panel original: millones de soles y m³,
* y conexiones en miles. Las otras series conservan su unidad de origen.
foreach v in cot gpe tercero dep afijo vp {
    replace nuevo_`v' = nuevo_`v'/1000000
}
replace nuevo_conex = nuevo_conex/1000
foreach v of local revisadas {
    quietly count if !missing(nuevo_`v') & ///
        (missing(`v') | abs(nuevo_`v'-`v') > 1e-10*max(1,abs(`v')))
    display as text "`v': observaciones actualizadas = " r(N)
    quietly count if missing(nuevo_`v') & year == 2024
    display as text "`v': observaciones sin dato nuevo en 2024 = " r(N)
    recast double `v'
    replace `v' = nuevo_`v' if !missing(nuevo_`v')
    drop nuevo_`v'
}

* Asignar el ingreso observado del departamento únicamente para 2024.
merge m:1 coddep year using `ee_ingreso', keep(master match) gen(ee_ing_merge)
assert ee_ing_merge == 3 if year == 2024
recast double ing
replace ing = ee_ing2024 if year == 2024
assert !missing(ing) & ing > 0 if year == 2024
drop ee_ing_merge ee_ing2024

* Incorporar el área de referencia y el WACC real por empresa y año.
capture drop area_km2
capture drop wacc_real_expectativas
merge 1:1 codep year using "`repo_root'/Data/area_ep.dta", ///
    keep(master match) keepusing(area_km2 wacc_real_expectativas)
assert _merge == 3
drop _merge

* Recalcular el área efectiva con el máximo de longitud de red
* hasta 2024, según la definición del panel original.
replace long_ra_lin = long_ra if year == 2024
drop max_long_ra prop_long_ra area_efectiva
bysort codep: egen double max_long_ra = max(long_ra_lin)
gen double prop_long_ra = long_ra_lin/max_long_ra if max_long_ra > 0 & !missing(max_long_ra)
gen double area_efectiva = area_km2*prop_long_ra
label variable area_efectiva "Área efectiva estimada (km²)"

* Mantener el período de estimación balanceado 2013–2024.
keep if inrange(year, `anio_ini', `anio_fin')
isid codep year
bysort codep (year): assert _N == `n_anios'
display as text "Período estimable con ingreso observado: `anio_ini'–`anio_fin'"
quietly count if ee_interp_cnf
display as text "CNF: observaciones interpoladas a partir del Excel = " r(N)
quietly count if ee_interp_agua_sub
display as text "Agua subterránea: observaciones interpoladas a partir del Excel = " r(N)

* No usar la tasa fija anterior.
assert !missing(wacc_real_expectativas)
capture drop wacc
gen double wacc = wacc_real_expectativas
label variable wacc "WACC real en soles con expectativas (proporción)"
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

* Insumo 3: Servicios de terceros
* tercero: gasto en servicios de terceros, en las mismas unidades de cot
confirm numeric variable tercero
gen x3 = vp
gen w3 = tercero / vp
label variable w3 "Costo de servicios de terceros (S/ m³ producido)"

* Insumo 4: Materiales y resto de insumos
gen x4 = vp
gen w4 = (cot - gpe - dep - tercero) / vp
label variable w4 "Costo del resto de insumos (S/ m³ producido)"

*------------------------------
* Costo total (anualizado)
*------------------------------

gen cto = x1*w1 + x2*w2 + x3*w3 + x4*w4
label variable cto "Costo total anual"

*------------------------------
* Cuotas de costos
*------------------------------

gen S1 = (x1 * w1 ) / cto
label variable S1 "Cuota del trabajo (%)"

gen S2 = (x2 * w2) / cto
label variable S2 "Cuota del capital (%)"

gen S3 = (x3 * w3) / cto
label variable S3 "Cuota de servicios de terceros (%)"

gen S4 = (x4 * w4) / cto
label variable S4 "Cuota del resto de insumos (%)"

* Identidad contable y suma de cuotas (tolerancias por redondeo)
assert abs(cto - (cot + wacc*afijo)) <= 1e-5*max(1, abs(cto)) if !missing(cto, cot, wacc, afijo)
assert abs(S1 + S2 + S3 + S4 - 1) < 1e-5 if !missing(S1, S2, S3, S4)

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
gen z2 = area_efectiva                          
label variable z2 "Área del servicio (km²)"

* Micromedición (proporción)
gen z3 = micro                      
replace z3 = 0.0001 if z3 == 0    // Evitar log(0) más adelante
label variable z3 "Micromedición (proporción)"

* Continuidad del servicio
gen z4 = cont
label variable z4 "Continuidad (horas/día)"

* Agua no facturada (misma serie cnf usada en EE_agrupado.do)
gen z5 = cnf
label variable z5 "Agua no facturada (%)"

* Presión media del servicio (control de calidad)
gen z6 = presion
label variable z6 "Presión del servicio (m.c.a.)"
count if missing(z6) | z6 <= 0
display as text "Observaciones con presión faltante o no positiva: " r(N)

*===================================================================
* VARIABLES DUMMIES
*===================================================================

*-----------------------------
* Tratamiento de aguas residuales
*-----------------------------
gen byte ee_tar_original_missing = missing(tar)
gen byte ee_fuente_original_missing = missing(agua_sub)
quietly count if missing(tar)
display as text "Registros con tratamiento faltante (imputados a cero): " r(N)
quietly count if missing(agua_sub)
display as text "Registros con fuente subterránea faltante: " r(N)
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
* VERIFICACIÓN Y FILTRADO DE IDs CON DATOS COMPLETOS (2013–2024)
*===================================================================

* Paso 1: Verifica si hay valores perdidos en las variables clave
egen complete_obs = rowmiss(y1 x1 w1 x2 w2 x3 w3 x4 w4 cto ///
                            z1 z2 z3 z4 z5 z6 ///
                            dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub)

* Precios, costos y variables en logaritmos deben ser positivos.
count if complete_obs == 0 & (w1 <= 0 | w2 <= 0 | w3 <= 0 | w4 <= 0 | cto <= 0)
display "Observaciones con precios o costos no positivos: " r(N)
gen datos_completos = (complete_obs == 0 & ///
    y1 > 0 & w1 > 0 & w2 > 0 & w3 > 0 & w4 > 0 & cto > 0 & ///
    z1 > 0 & z2 > 0 & z3 > 0 & z4 > 0 & z5 > 0 & z6 > 0)
label variable datos_completos "Observación con datos completos (0 = incompleta, 1 = completa)"

* Paso 2: Contar años completos por empresa
bysort id (year): egen count_complete_years = total(datos_completos)
label variable count_complete_years "Años con datos completos por empresa"

* Paso 3: Marcar empresas con todos los años completos
gen datos_completos_periodo = (count_complete_years == `n_anios')
label variable datos_completos_periodo "Empresa con datos completos todo el período"

* Paso 4: Contar empresas completas
egen num_obs_completas = total(datos_completos_periodo)
gen num_ids_completos = num_obs_completas / `n_anios'  // Observaciones por empresa en el período
di "El número de IDs con datos completos es: `=num_ids_completos'"

* Auditoría previa al filtro: no modifica el criterio original.
preserve
bysort id (year): gen byte ee_audit_tag = _n == 1
gen byte ee_exclusion_manual = inlist(codep, 8, 9, 47)
gen byte ee_incluida = datos_completos_periodo == 1 & !ee_exclusion_manual
bysort id: egen ee_reg_min = min(region)
bysort id: egen ee_reg_max = max(region)
bysort id: egen ee_reg_miss = total(missing(region))
bysort id: egen ee_tar_miss = total(ee_tar_original_missing)
bysort id: egen ee_fuente_miss = total(ee_fuente_original_missing)
bysort id: egen ee_presion_invalida = total(missing(z6) | z6 <= 0)
keep if ee_audit_tag
keep id region ee_reg_min ee_reg_max ee_reg_miss ee_tar_miss ee_fuente_miss ee_presion_invalida count_complete_years datos_completos_periodo ee_exclusion_manual ee_incluida
sort id
list id region count_complete_years ee_exclusion_manual ee_incluida, noobs
tab region ee_incluida, missing
capture noisily export excel using "auditoria_muestra_desagregado.xlsx", sheet("empresas") firstrow(variables) replace
restore

* Detalle empresa-año: identificar partidas faltantes o precios no positivos.
preserve
gen byte ee_exclusion_manual = inlist(codep, 8, 9, 47)
gen byte ee_incluida = datos_completos_periodo == 1 & !ee_exclusion_manual
keep id year Siglas cot gpe dep tercero afijo ing wacc w1 w2 w3 w4 ///
    S1 S2 S3 S4 z1 z2 micro z3 z4 cnf z5 z6 agua_sub ///
    ee_interp_cnf ee_interp_agua_sub complete_obs datos_completos ///
    count_complete_years datos_completos_periodo ee_exclusion_manual ee_incluida
sort id year
capture noisily export excel using "auditoria_muestra_desagregado.xlsx", ///
    sheet("observaciones") firstrow(variables) sheetreplace
restore

* Paso 5: Filtrar empresas con datos completos y excluir outliers
keep if datos_completos_periodo == 1 & !inlist(codep, 8, 9, 47) // EPSEL (29) se incluye si cumple los 12 años válidos
assert datos_completos == 1
bysort id (year): assert _N == `n_anios'
if _N == 0 {
    display as error "No hay empresas con `n_anios' observaciones válidas."
    exit 2000
}
display "Observaciones de la muestra definitiva: " _N
display "Empresas de la muestra definitiva: " _N/`n_anios'

* Recentrar la tendencia en la muestra definitiva.
quietly summarize t0, detail
replace t = t0 - r(p50)
replace t2 = 0.5 * t^2

*===================================================================
* TRANSFORMACIÓN DE VARIABLES
*===================================================================

*------------------------------
* Costo total normalizado
*------------------------------
gen ln_C_norm = ln(cto / w4)  // Costo total normalizado respecto al insumo numeraire

*------------------------------
* Precios relativos (resto de insumos, w4, es el numerario)
*------------------------------
gen p1 = w1 / w4
gen p2 = w2 / w4
gen p3 = w3 / w4

*------------------------------
* Logaritmos, normalización y términos cuadráticos
*------------------------------
local basevars y1 p1 p2 p3 z1 z2 z3 z4 z5 z6

foreach var of local basevars {
    gen ln_`var' = ln(`var')
    
    quietly summarize ln_`var', detail
    gen ln_`var'_norm = ln_`var' - r(p50)
    
    gen ln_`var'_norm_2 = 0.5 * ln_`var'_norm^2
}

*------------------------------
* Interacciones: Output × Precios
*------------------------------
foreach p in ln_p1_norm ln_p2_norm ln_p3_norm {
    gen ln_y1_norm_`p' = ln_y1_norm * `p'
}

*------------------------------
* Interacciones: Precios × Precios (sin repetición)
*------------------------------
gen ln_p1_norm_ln_p2_norm = ln_p1_norm * ln_p2_norm
gen ln_p1_norm_ln_p3_norm = ln_p1_norm * ln_p3_norm
gen ln_p2_norm_ln_p3_norm = ln_p2_norm * ln_p3_norm

*------------------------------
* Interacciones: Output × Variables ambientales
*------------------------------
foreach z in ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm {
    gen ln_y1_norm_`z' = ln_y1_norm * `z'
}

*------------------------------
* Interacciones: Precios × Variables ambientales
*------------------------------
foreach p in ln_p1_norm ln_p2_norm ln_p3_norm  {
    foreach z in ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm {
        gen `p'_`z' = `p' * `z'
    }
}

*------------------------------
* Interacciones: Ambientales × Ambientales (únicas combinaciones)
*------------------------------
local zvars ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm
forvalues i = 1/5 {
    local zi : word `i' of `zvars'
    forvalues j = `=`i'+1'/6 {
        local zj : word `j' of `zvars'
        gen `zi'_`zj' = `zi' * `zj'
    }
}

*------------------------------
* Interacciones: Tendencia × Variables normalizadas
*------------------------------
local norm_vars ln_y1_norm ln_p1_norm ln_p2_norm ln_p3_norm ///
               ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm

foreach var of local norm_vars {
    gen `var'_t = `var' * t
}
*===================================================================
* ESTIMACIÓN DEL MODELO TRANSLOG CON SISTEMA SUR
*===================================================================

* Variables ambientales activas
local zvars z1 z2 z3 z4 z5 z6

* Variables z con interacción temporal
local z_time z1 z2

* Inicializar listas
local lineales    "ln_y1_norm ln_p1_norm ln_p2_norm ln_p3_norm"
local cuadraticos "ln_y1_norm_2 ln_p1_norm_2 ln_p2_norm_2 ln_p3_norm_2"
local y_p         "ln_y1_norm_ln_p1_norm ln_y1_norm_ln_p2_norm ln_y1_norm_ln_p3_norm"
local p_p         "ln_p1_norm_ln_p2_norm ln_p1_norm_ln_p3_norm ln_p2_norm_ln_p3_norm"
local y_z         ""
local p_z         ""
local z_z         ""
local cuotas      "ln_p1_norm ln_p2_norm ln_p3_norm ln_y1_norm t"
local tiempo      "t t2 ln_y1_norm_t ln_p1_norm_t ln_p2_norm_t ln_p3_norm_t"
local dummies     "dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub region_sierra region_selva"

* Construcción automática
foreach z of local zvars {
    local lineales `lineales' ln_`z'_norm
    local cuadraticos `cuadraticos' ln_`z'_norm_2
    local y_z `y_z' ln_y1_norm_ln_`z'_norm
    local p_z `p_z' ln_p1_norm_ln_`z'_norm ln_p2_norm_ln_`z'_norm ln_p3_norm_ln_`z'_norm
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
constraint `c' _b[S1:_cons] = _b[ln_C_norm:ln_p1_norm]
local ++c

constraint `c' _b[S1:ln_p1_norm] = _b[ln_C_norm:ln_p1_norm_2]
local ++c

constraint `c' _b[S1:ln_p2_norm] = _b[ln_C_norm:ln_p1_norm_ln_p2_norm]
local ++c

constraint `c' _b[S1:ln_p3_norm] = _b[ln_C_norm:ln_p1_norm_ln_p3_norm]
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
constraint `c' _b[S2:_cons] = _b[ln_C_norm:ln_p2_norm]
local ++c

constraint `c' _b[S2:ln_p1_norm] = _b[ln_C_norm:ln_p1_norm_ln_p2_norm]
local ++c

constraint `c' _b[S2:ln_p2_norm] = _b[ln_C_norm:ln_p2_norm_2]
local ++c

constraint `c' _b[S2:ln_p3_norm] = _b[ln_C_norm:ln_p2_norm_ln_p3_norm]
local ++c

constraint `c' _b[S2:ln_y1_norm] = _b[ln_C_norm:ln_y1_norm_ln_p2_norm]
local ++c

foreach z of local zvars {
    constraint `c' _b[S2:ln_`z'_norm] = _b[ln_C_norm:ln_p2_norm_ln_`z'_norm]
    local ++c
}

constraint `c' _b[S2:t] = _b[ln_C_norm:ln_p2_norm_t]
local ++c

*---------------------------
* Restricciones para S3
*---------------------------
constraint `c' _b[S3:_cons] = _b[ln_C_norm:ln_p3_norm]
local ++c

constraint `c' _b[S3:ln_p1_norm] = _b[ln_C_norm:ln_p1_norm_ln_p3_norm]
local ++c

constraint `c' _b[S3:ln_p2_norm] = _b[ln_C_norm:ln_p2_norm_ln_p3_norm]
local ++c

constraint `c' _b[S3:ln_p3_norm] = _b[ln_C_norm:ln_p3_norm_2]
local ++c

constraint `c' _b[S3:ln_y1_norm] = _b[ln_C_norm:ln_y1_norm_ln_p3_norm]
local ++c

foreach z of local zvars {
    constraint `c' _b[S3:ln_`z'_norm] = _b[ln_C_norm:ln_p3_norm_ln_`z'_norm]
    local ++c
}

constraint `c' _b[S3:t] = _b[ln_C_norm:ln_p3_norm_t]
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
    (S2 = `cuotas') ///
    (S3 = `cuotas'), ///
    const(1/`nconstraints') corr isure small dfk

* Especificación reusable para estimaciones de sensibilidad, con las mismas restricciones.
local ee_surspec "sureg (ln_C_norm = `lineales' `cuadraticos' `y_p' `p_p' `y_z' `p_z' `z_z' `dummies' `tiempo') (S1 = `cuotas') (S2 = `cuotas') (S3 = `cuotas'), const(1/`nconstraints') isure"

* Guardamos el modelo estimado
estimates store modelo_sur
assert e(sample) == 1

* Contraste conjunto de la contribución de la presión (11 parámetros).
* La presión se mantiene fija en las trayectorias de escala y densidad.
test ///
    ([ln_C_norm]ln_z6_norm = 0) ///
    ([ln_C_norm]ln_z6_norm_2 = 0) ///
    ([ln_C_norm]ln_y1_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_p1_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_p2_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_p3_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_z1_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_z2_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_z3_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_z4_norm_ln_z6_norm = 0) ///
    ([ln_C_norm]ln_z5_norm_ln_z6_norm = 0)

* Comparación sin presión: misma muestra, precios, normalización y restricciones.
* Imponer cero a los once parámetros reproduce el modelo de cinco controles.
local c_sin = `nconstraints' + 1
foreach termino in ln_z6_norm ln_z6_norm_2 ln_y1_norm_ln_z6_norm ///
    ln_p1_norm_ln_z6_norm ln_p2_norm_ln_z6_norm ln_p3_norm_ln_z6_norm ///
    ln_z1_norm_ln_z6_norm ln_z2_norm_ln_z6_norm ln_z3_norm_ln_z6_norm ///
    ln_z4_norm_ln_z6_norm ln_z5_norm_ln_z6_norm {
    constraint `c_sin' _b[ln_C_norm:`termino'] = 0
    local ++c_sin
}
local n_sin = `c_sin' - 1
capture noisily sureg ///
    (ln_C_norm = `lineales' `cuadraticos' `y_p' `p_p' `y_z' `p_z' `z_z' `dummies' `tiempo') ///
    (S1 = `cuotas') (S2 = `cuotas') (S3 = `cuotas'), ///
    const(1/`n_sin') isure small dfk
if _rc == 0 {
    assert e(sample) == 1
    estimates store modelo_sur_sin_presion
}
else display as error "No convergió el modelo sin presión; se conserva el modelo ampliado."
estimates restore modelo_sur
esttab modelo_sur using "resultados_sur_desagregado.csv", ///
keep(ln_C_norm:) not label replace ///
star(* 0.10 ** 0.05 *** 0.01)
*---------------------------------------------------
* Cálculo de economías de densidad de producción,
* densidad de clientes y economías de escala
*---------------------------------------------------
* Restaurar resultados antes de estos cálculos
estimates restore modelo_sur

*===============================================================*
* Elasticidades-precio de demanda y de sustitución de Morishima
* Errores estándar mediante método delta; punto de expansión.
* 1: Trabajo; 2: Capital; 3: Terceros; 4: Resto de insumos.
*===============================================================*

estimates restore modelo_sur

local s1 "_b[S1:_cons]"
local s2 "_b[S2:_cons]"
local s3 "_b[S3:_cons]"
local s4 "(1 - _b[S1:_cons] - _b[S2:_cons] - _b[S3:_cons])"

* Parámetros de precios estimados y recuperados por homogeneidad
local g11 "_b[ln_C_norm:ln_p1_norm_2]"
local g12 "_b[ln_C_norm:ln_p1_norm_ln_p2_norm]"
local g13 "_b[ln_C_norm:ln_p1_norm_ln_p3_norm]"
local g22 "_b[ln_C_norm:ln_p2_norm_2]"
local g23 "_b[ln_C_norm:ln_p2_norm_ln_p3_norm]"
local g33 "_b[ln_C_norm:ln_p3_norm_2]"
local g14 "(-`g11' - `g12' - `g13')"
local g24 "(-`g12' - `g22' - `g23')"
local g34 "(-`g13' - `g23' - `g33')"
local g44 "(`g11' + `g22' + `g33' + 2*(`g12' + `g13' + `g23'))"

* A. Elasticidades-precio de demanda condicionada
nlcom ///
    (eta_11: `g11'/`s1' + `s1' - 1) ///
    (eta_12: `g12'/`s1' + `s2') ///
    (eta_13: `g13'/`s1' + `s3') ///
    (eta_14: `g14'/`s1' + `s4') ///
    (eta_21: `g12'/`s2' + `s1') ///
    (eta_22: `g22'/`s2' + `s2' - 1) ///
    (eta_23: `g23'/`s2' + `s3') ///
    (eta_24: `g24'/`s2' + `s4') ///
    (eta_31: `g13'/`s3' + `s1') ///
    (eta_32: `g23'/`s3' + `s2') ///
    (eta_33: `g33'/`s3' + `s3' - 1) ///
    (eta_34: `g34'/`s3' + `s4') ///
    (eta_41: `g14'/`s4' + `s1') ///
    (eta_42: `g24'/`s4' + `s2') ///
    (eta_43: `g34'/`s4' + `s3') ///
    (eta_44: `g44'/`s4' + `s4' - 1)

* Conservar resultados para las tablas (sin repetir nlcom).
matrix EE_ETA_b = r(b)
matrix EE_ETA_V = r(V)

* B. Elasticidades de Morishima: M_ij = eta_ij - eta_jj
nlcom ///
    (M_12: (`g12'/`s1' + `s2') - (`g22'/`s2' + `s2' - 1)) ///
    (M_13: (`g13'/`s1' + `s3') - (`g33'/`s3' + `s3' - 1)) ///
    (M_14: (`g14'/`s1' + `s4') - (`g44'/`s4' + `s4' - 1)) ///
    (M_21: (`g12'/`s2' + `s1') - (`g11'/`s1' + `s1' - 1)) ///
    (M_23: (`g23'/`s2' + `s3') - (`g33'/`s3' + `s3' - 1)) ///
    (M_24: (`g24'/`s2' + `s4') - (`g44'/`s4' + `s4' - 1)) ///
    (M_31: (`g13'/`s3' + `s1') - (`g11'/`s1' + `s1' - 1)) ///
    (M_32: (`g23'/`s3' + `s2') - (`g22'/`s2' + `s2' - 1)) ///
    (M_34: (`g34'/`s3' + `s4') - (`g44'/`s4' + `s4' - 1)) ///
    (M_41: (`g14'/`s4' + `s1') - (`g11'/`s1' + `s1' - 1)) ///
    (M_42: (`g24'/`s4' + `s2') - (`g22'/`s2' + `s2' - 1)) ///
    (M_43: (`g34'/`s4' + `s3') - (`g33'/`s3' + `s3' - 1))

matrix EE_MOR_b = r(b)
matrix EE_MOR_V = r(V)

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
    + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm ///
    + _b[ln_C_norm:ln_y1_norm_ln_z6_norm] * ln_z6_norm ///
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
matrix EE_EPD = (r(N), r(p10), r(p25), r(p50), r(p75), r(p90))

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
    + _b[ln_C_norm:ln_p3_norm_ln_z1_norm] * ln_p3_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z6_norm] * ln_z6_norm ///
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
matrix EE_ECD = (r(N), r(p10), r(p25), r(p50), r(p75), r(p90))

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
    + _b[ln_C_norm:ln_p3_norm_ln_z2_norm] * ln_p3_norm ///
    + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z1_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * ln_z3_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * ln_z4_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * ln_z5_norm ///
    + _b[ln_C_norm:ln_z2_norm_ln_z6_norm] * ln_z6_norm ///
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
matrix EE_ES = (r(N), r(p10), r(p25), r(p50), r(p75), r(p90))

*---------------------------------------------------*
* 11. Resumen final
*---------------------------------------------------*
* Resumen de percentiles ya calculados
matrix EE_SCALE = (EE_EPD \ EE_ECD \ EE_ES)
matrix rownames EE_SCALE = EPD ECD ES
matrix colnames EE_SCALE = N P10 P25 P50 P75 P90
matrix list EE_SCALE

* Las estadísticas anuales se calculan una sola vez en Exportar_Graficos.do.

*---------------------------------------------------*
* 12. Chequeos de regularidad
*---------------------------------------------------*
count if elas_costo_y <= 0
count if suma_elast_ECD <= 0
count if suma_elast_ES <= 0

*---------------------------------------------------*
* Pruebas conjuntas sobre el cambio tecnológico
*---------------------------------------------------*
estimates restore modelo_sur

* 1. H0: ausencia de cambio tecnológico sesgado hacia insumos
display as text "Prueba 1: componente no neutral (precios)"
test ([ln_C_norm]ln_p1_norm_t = 0) ///
     ([ln_C_norm]ln_p2_norm_t = 0) ///
     ([ln_C_norm]ln_p3_norm_t = 0)
matrix EE_TC1 = (r(F), r(chi2), r(p))

* 2. H0: ausencia de interacción tecnológica con la estructura
*    productiva (volumen, conexiones y área servida)
display as text "Prueba 2: interacción con la estructura productiva"
test ([ln_C_norm]ln_y1_norm_t = 0) ///
     ([ln_C_norm]ln_z1_norm_t = 0) ///
     ([ln_C_norm]ln_z2_norm_t = 0)
matrix EE_TC2 = (r(F), r(chi2), r(p))

* 3. H0: ausencia del componente neutral
display as text "Prueba 3: componente neutral"
test ([ln_C_norm]t = 0) ///
     ([ln_C_norm]t2 = 0)
matrix EE_TC3 = (r(F), r(chi2), r(p))

* 4. H0: ausencia de cambio tecnológico en toda la función de costos
display as text "Prueba 4: cambio tecnológico total"
test ([ln_C_norm]t = 0) ///
     ([ln_C_norm]t2 = 0) ///
     ([ln_C_norm]ln_y1_norm_t = 0) ///
     ([ln_C_norm]ln_p1_norm_t = 0) ///
     ([ln_C_norm]ln_p2_norm_t = 0) ///
     ([ln_C_norm]ln_p3_norm_t = 0) ///
     ([ln_C_norm]ln_z1_norm_t = 0) ///
     ([ln_C_norm]ln_z2_norm_t = 0)
matrix EE_TC4 = (r(F), r(chi2), r(p))

* Matriz de pruebas conjuntas (F o chi-cuadrado y probabilidad).
matrix EE_TECH = (EE_TC1 \ EE_TC2 \ EE_TC3 \ EE_TC4)
matrix rownames EE_TECH = no_neutral estructura neutral total
matrix colnames EE_TECH = F chi2 p
matrix list EE_TECH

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
  + _b[ln_C_norm:ln_p3_norm_t] * ln_p3_norm ///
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
  + _b[ln_C_norm:ln_p3_norm_t] * ln_p3_norm ///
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

* La descomposición anual se exporta en Exportar_Graficos.do.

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
scalar m_p3 = 0
scalar m_z3 = 0
scalar m_z4 = 0
scalar m_z5 = 0
scalar m_z6 = 0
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
            + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * m_p3 ///
            + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * m_z3 ///
            + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * m_z4 ///
            + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * m_z5 ///
             + _b[ln_C_norm:ln_y1_norm_ln_z6_norm] * m_z6 ///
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
            + _b[ln_C_norm:ln_p3_norm_ln_z1_norm] * m_p3 ///
            + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * m_z3 ///
            + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * m_z4 ///
            + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * m_z5 ///
             + _b[ln_C_norm:ln_z1_norm_ln_z6_norm] * m_z6 ///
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
            + _b[ln_C_norm:ln_p3_norm_ln_z2_norm] * m_p3 ///
            + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * m_z3 ///
            + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * m_z4 ///
            + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * m_z5 ///
             + _b[ln_C_norm:ln_z2_norm_ln_z6_norm] * m_z6 ///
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
* RESUMEN ESTADÍSTICO DE LAS VARIABLES (2013–2024)
*===================================================================

* Calcular estadísticas descriptivas una sola vez en la muestra SUR.
estimates restore modelo_sur
tabstat cto y1 w1 w2 w3 w4 z1 z2 z3 z4 z5 z6 ///
    region_sierra region_selva dummy_tar_gt_0 dummy_tar_gt_60 ///
    d_sup d_sub S1 S2 S3 S4 if e(sample), ///
    stat(N p50 mean sd min max) columns(statistics) save
matrix EE_DESC = r(StatTotal)'
matrix rownames EE_DESC = cto y1 w1 w2 w3 w4 z1 z2 z3 z4 z5 z6 ///
    region_sierra region_selva dummy_tar_gt_0 dummy_tar_gt_60 ///
    d_sup d_sub S1 S2 S3 S4
matrix colnames EE_DESC = N mediana media DE minimo maximo

*===================================================================
* EXPORTACIÓN AUTOMÁTICA DE RESULTADOS A LATEX
*===================================================================
* El módulo utiliza las matrices calculadas arriba; no reestima.
do "`repo_root'/Exportar_LaTeX.do" "`repo_root'"
do "`repo_root'/Exportar_Graficos.do" "`repo_root'"
do "`repo_root'/Resultados_adicionales.do" "`repo_root'"

* Auditoría y sensibilidad: no reemplazan tablas base del artículo.
* Transmitir la especificación mediante una global temporal: la coma del comando SUR no debe entrar en los argumentos de do.
global EE_ROBUST_SURSPEC "`ee_surspec'"
capture noisily do "`repo_root'/Robustez_desagregado.do" "`repo_root'"
local ee_robust_rc = _rc
macro drop EE_ROBUST_SURSPEC
if `ee_robust_rc' display as error "El módulo de robustez terminó con error; las tablas base se conservaron."


* Diagnóstico de influencia por empresa (no altera tablas ni estimación base).
global EE_INF_FIT "sureg (ln_C_norm = `lineales' `cuadraticos' `y_p' `p_p' `y_z' `p_z' `z_z' `dummies' `tiempo') (S1 = `cuotas') (S2 = `cuotas') (S3 = `cuotas')"
global EE_INF_OPTIONS "const(1/`nconstraints') isure small dfk"
global EE_INF_COSTVARS "`lineales' `cuadraticos' `y_p' `p_p' `y_z' `p_z' `z_z' `dummies' `tiempo'"
capture noisily do "`repo_root'/Influencia_desagregado.do" "`repo_root'"
local ee_inf_rc = _rc
macro drop EE_INF_FIT EE_INF_OPTIONS EE_INF_COSTVARS
estimates restore modelo_sur
if `ee_inf_rc' display as error "El módulo de influencia terminó con error; se conserva la estimación principal."
