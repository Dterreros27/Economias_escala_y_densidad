*===============================================================
* CONSTRUCCIÓN DEL PANEL DE EMPRESAS PRESTADORAS
*===============================================================

clear all
set more off

cd "C:\Users\Lenovo\Documents\GitHub\Economias_escala_y_densidad\Data"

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

merge m:1 codep using area_ep.dta, keepusing(area_km2)

keep if _merge == 3
drop _merge

*===============================================================
* 8. VARIABLES ADICIONALES
*===============================================================

*---------------------------------------------------------------
* WACC
*---------------------------------------------------------------

replace wacc = 0.04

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