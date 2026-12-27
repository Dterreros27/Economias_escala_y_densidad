*===============================================================
* CONSTRUCCIÓN DEL PANEL DE EMPRESAS PRESTADORAS
*===============================================================

clear all
set more off

* Ejecutar desde Data, desde la raíz del repositorio o con una ruta explícita.
args data_dir
if "`data_dir'" == "" {
    local userhome : env USERPROFILE
    local onedrive : env OneDrive
    local nombre_repo "Economias_escala_y_densidad"
    foreach candidato in "`c(pwd)'" "`c(pwd)'/Data" "$repo/Data" ///
        "`userhome'/Documents/GitHub/`nombre_repo'/Data" ///
        "`userhome'/Documentos/GitHub/`nombre_repo'/Data" ///
        "`onedrive'/Documents/GitHub/`nombre_repo'/Data" ///
        "`onedrive'/Documentos/GitHub/`nombre_repo'/Data" {
        capture confirm file "`candidato'/Base_WACC_estudios_tarifarios_2013_2024.xlsx"
        if _rc == 0 {
            local data_dir "`candidato'"
            continue, break
        }
    }
}
if "`data_dir'" == "" {
    display as error "No se encontró Data. Indique su ruta como argumento."
    exit 601
}
cd "`data_dir'"

*===============================================================
* 1. IMPORTACIÓN Y CONSOLIDACIÓN DEL ARCHIVO PRINCIPAL
*===============================================================

import excel using "Consolidado_agua.xlsx", describe

local n_sheets = r(N_worksheet)

* Guardar nombres originales de hojas y crear nombres válidos de variables
forvalues i = 1/`n_sheets' {
    local sheet`i' `"`r(worksheet_`i')'"'
    local var`i' = strtoname(`"`sheet`i''"')
    local var`i' = substr("`var`i''", 1, 32)

    display as text "Hoja `i': `sheet`i'' -> variable: `var`i''"
}

* Importar cada hoja, pasarla de formato ancho a largo y guardarla temporalmente
forvalues i = 1/`n_sheets' {

    import excel using "Consolidado_agua.xlsx", ///
        sheet(`"`sheet`i''"') cellrange(A2:T52) firstrow clear

    destring Codigo, gen(cod) force
    drop Codigo

    keep cod Y*

    reshape long Y, i(cod) j(year)

    capture destring Y, replace force

    rename Y `var`i''

    save `var`i'', replace
}

* Unir todas las hojas en una sola base panel
use `var1', clear

forvalues i = 2/`n_sheets' {
    merge 1:1 cod year using `var`i''.dta, nogenerate
    erase `var`i''.dta
}

save data_ep, replace

*===============================================================
* 2. CONFIGURACIÓN COMO PANEL
*===============================================================

tsset cod year

*===============================================================
* 3. INTERPOLACIÓN DE VARIABLES PRINCIPALES
*===============================================================

sort cod year

*---------------------------------------------------------------
* Variables interpoladas respecto al tiempo
*---------------------------------------------------------------

local vars_year ///
    cnf conex reclamo tercero agua_sub ptercero ///
    vf vp importe vrar gpe presion micro cont co_adj

foreach v of local vars_year {

    capture confirm variable `v'

    if !_rc {
        bysort cod (year): ipolate `v' year, gen(in_`v')
        drop `v'
        rename in_`v' `v'
    }
}

*---------------------------------------------------------------
* Etiquetas y formatos
*---------------------------------------------------------------

label variable vf "Volumen facturado"
format vf %12.0fc

label variable vp "Volumen producido"
format vp %12.0fc

format importe %12.0fc
format gpe %12.0fc

*---------------------------------------------------------------
* Tarifa media
*---------------------------------------------------------------

gen tmedia = importe / vf
format tmedia %12.3f

*---------------------------------------------------------------
* Longitud de red
*---------------------------------------------------------------

bysort cod (year): mipolate long_ra year, ///
    gen(long_ra_lin) linear epolate

*---------------------------------------------------------------
* Tratamiento de aguas residuales
*---------------------------------------------------------------

gen tar2 = vtar / vrar

*---------------------------------------------------------------
* Depreciación
* Nota: se interpola en función del activo fijo, como en el código original.
*---------------------------------------------------------------

bysort cod (afijo): ipolate dep afijo, gen(in_dep)
replace in_dep = dep if missing(in_dep) & !missing(dep)

drop dep
rename in_dep dep

*===============================================================
* 4. RENOMBRAR IDENTIFICADOR DE EMPRESA
*===============================================================

rename cod codep

xtset codep year

*===============================================================
* 5. CONSTRUCCIÓN Y DEPURACIÓN DE VARIABLE LABOR
*===============================================================

gen labor = Labor * conex / 1000

save data_ep, replace

*===============================================================
* 6. IMPORTACIÓN DE BASES AUXILIARES
*===============================================================

*---------------------------------------------------------------
* Ingreso por departamento
*---------------------------------------------------------------

import excel "Ingreso.xlsx", ///
    sheet("SIECYSC-INEI") cellrange(A4:V29) firstrow clear

reshape long Y, i(Departamento) j(year)

rename Y ing

save ingreso.dta, replace

*---------------------------------------------------------------
* Región de la empresa prestadora
*---------------------------------------------------------------

import excel "Region_EP.xlsx", ///
    sheet("Sheet1") firstrow clear

save region_ep.dta, replace

*---------------------------------------------------------------
* Área de la empresa prestadora
*---------------------------------------------------------------

import excel "area_ep.xlsx", ///
    sheet("Hoja1") firstrow clear

* Conservar el área por empresa y construir la dimensión anual 2007-2024.
* El WACC de la hoja 04_WACC solo está disponible desde 2013.
isid codep
expand 18
bysort codep: gen int year = 2006 + _n
isid codep year
tempfile area_panel
save `area_panel'

import excel "Base_WACC_estudios_tarifarios_2013_2024.xlsx", ///
    sheet("04_WACC") cellrange(B5:F605) firstrow clear
keep id_ep anio wacc_real_expectativas
rename (id_ep anio) (codep year)
isid codep year
assert inrange(year, 2013, 2024)
assert !missing(wacc_real_expectativas)
recast double wacc_real_expectativas
tempfile wacc_panel
save `wacc_panel'

use `area_panel', clear
merge 1:1 codep year using `wacc_panel'
assert _merge == 3 if inrange(year, 2013, 2024)
assert _merge == 1 if year < 2013
assert !missing(wacc_real_expectativas) if inrange(year, 2013, 2024)
drop _merge
label variable wacc_real_expectativas "WACC real en soles con expectativas (proporción)"
format wacc_real_expectativas %10.6f
sort codep year
save area_ep.dta, replace

*===============================================================
* 7. MERGE DE BASE PRINCIPAL CON BASES AUXILIARES
*===============================================================

use data_ep, clear

*---------------------------------------------------------------
* Departamento de operación de la empresa
*---------------------------------------------------------------

merge m:1 codep using ep_dep.dta, ///
    nogenerate keepusing(coddep coddep2)

*---------------------------------------------------------------
* Ingreso por departamento
*---------------------------------------------------------------

merge m:1 coddep year using ingreso.dta

keep if _merge == 3
drop _merge

*---------------------------------------------------------------
* Región geográfica
*---------------------------------------------------------------

merge m:1 codep using region_ep.dta

keep if _merge == 3
drop _merge

encode Region, generate(region)

*---------------------------------------------------------------
* Área servida
*---------------------------------------------------------------

merge 1:1 codep year using area_ep.dta, ///
    keep(master match) keepusing(area_km2 wacc_real_expectativas)
assert _merge == 3
drop _merge

*===============================================================
* 8. VARIABLES ADICIONALES
*===============================================================

*---------------------------------------------------------------
* WACC
*---------------------------------------------------------------

* Mantener el supuesto anterior solo para los años sin cobertura del Excel.
recast double wacc
replace wacc = 0.04 if year < 2013
replace wacc = wacc_real_expectativas if inrange(year, 2013, 2024)
assert !missing(wacc) if inrange(year, 2013, 2024)

*---------------------------------------------------------------
* Tipo de empresa según número de conexiones
*---------------------------------------------------------------

gen tipo = 1

replace tipo = 2 if conex >= 15000   & conex < 40000
replace tipo = 3 if conex >= 40000   & conex < 100000
replace tipo = 4 if conex >= 100000  & conex < 1000000
replace tipo = 5 if conex >= 1000000

label define tipo ///
    1 "P" ///
    2 "M" ///
    3 "G1" ///
    4 "G2" ///
    5 "S", replace

label values tipo tipo

*===============================================================
* 9. EXPORTACIÓN DEL PANEL SIN REESCALAR
*===============================================================

export delimited using "Panel_data_EP.csv", replace

export excel using "Panel_data_EP.xlsx", ///
    firstrow(variables) replace

*===============================================================
* 10. REESCALAMIENTO DE VARIABLES
*===============================================================

replace conex   = conex   / 1000
replace vp      = vp      / 1000000
replace tercero = tercero / 1000000
replace gpe     = gpe     / 1000000
replace dep     = dep     / 1000000
replace afijo   = afijo   / 1000000
replace cot     = cot     / 1000000

*===============================================================
* 11. CÁLCULO DE ÁREA EFECTIVA
*===============================================================

* Paso 1: máximo de red por empresa
egen max_long_ra = max(long_ra_lin), by(codep)

* Paso 2: proporción relativa de red en cada año
gen prop_long_ra = long_ra_lin / max_long_ra

* Paso 3: área efectiva
gen area_efectiva = area_km2 * prop_long_ra

label variable max_long_ra   "Máxima longitud de red por empresa"
label variable prop_long_ra  "Proporción relativa de longitud de red"
label variable area_efectiva "Área efectiva estimada"

*===============================================================
* 12. GUARDADO FINAL
*===============================================================

save data_ep, replace