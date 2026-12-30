* Auditoría de regularidad, inferencia y sensibilidad. Ejecutar desde EE_desagregado.do.
* Los resultados se guardan aparte y no alimentan automáticamente las tablas base.
args repo
local surspec "$EE_ROBUST_SURSPEC"
if "`surspec'" == "" {
    display as error "Ejecute EE_desagregado.do para construir la especificación y restricciones."
    exit 198
}
estimates restore modelo_sur
assert e(sample) == 1
local workbook "`c(pwd)'/robustez_desagregado.xlsx"
tempfile regsum robustsum
tempname pr ph
local nbase = _N
capture log close ee_rob
capture log using "`c(pwd)'/robustez_desagregado.log", text replace name(ee_rob)

*---------------------------------------------------------------
* 1. Regularidad teórica evaluada en la muestra
* H normalizada = Gamma + s*s' - diag(s), congruente con Hessiana en precios.
* Participaciones predichas a partir de las derivadas del costo, no observadas.
*---------------------------------------------------------------
preserve
gen double ee_r_s1 = _b[ln_C_norm:ln_p1_norm] + _b[ln_C_norm:ln_p1_norm_2]*ln_p1_norm + _b[ln_C_norm:ln_p1_norm_ln_p2_norm]*ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm]*ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p1_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p1_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p1_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p1_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_p1_norm_t]*t
gen double ee_r_s2 = _b[ln_C_norm:ln_p2_norm] + _b[ln_C_norm:ln_p1_norm_ln_p2_norm]*ln_p1_norm + _b[ln_C_norm:ln_p2_norm_2]*ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm]*ln_y1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p2_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p2_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p2_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p2_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p2_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_p2_norm_t]*t
gen double ee_r_s3 = 1-ee_r_s1-ee_r_s2
gen byte ee_r_monprod = elas_costo_y >= 0 if !missing(elas_costo_y)
gen byte ee_r_monprec = (min(ee_r_s1,ee_r_s2,ee_r_s3) >= -1e-8) if !missing(ee_r_s1,ee_r_s2,ee_r_s3)
gen double ee_r_eigmax = .
tempname G
matrix `G' = J(3,3,0)
forvalues i=1/2 {
    forvalues j=`i'/2 {
        local term "ln_p`i'_norm_ln_p`j'_norm"
        if `i'==`j' local term "ln_p`i'_norm_2"
        matrix `G'[`i',`j'] = _b[ln_C_norm:`term']
        matrix `G'[`j',`i'] = `G'[`i',`j']
    }
}
forvalues i=1/2 {
    matrix `G'[`i',3] = -`G'[`i',1]-`G'[`i',2]
    matrix `G'[3,`i'] = `G'[`i',3]
}
matrix `G'[3,3] = -`G'[3,1]-`G'[3,2]
mata:
    ee_g = st_matrix("`G'")
    ee_s = st_data(., ("ee_r_s1","ee_r_s2","ee_r_s3"))
    ee_ev = J(rows(ee_s),1,.)
    for (ee_i=1; ee_i<=rows(ee_s); ee_i++) {
        ee_v = ee_s[ee_i,.]'
        if (sum(ee_v:>=.)==0) {
            ee_h = ee_g + ee_v*ee_v' - diag(ee_v)
            ee_ev[ee_i] = max(symeigenvalues(ee_h))
        }
    }
    st_store(., "ee_r_eigmax", ee_ev)
end
gen byte ee_r_concav = ee_r_eigmax <= 1e-8 if !missing(ee_r_eigmax)
gen byte ee_r_conjunta = ee_r_monprod & ee_r_monprec & ee_r_concav if !missing(ee_r_monprod,ee_r_monprec,ee_r_concav)
postfile `pr' str30 condicion long N evaluadas cumple double porcentaje using "`regsum'", replace
foreach v in monprod monprec concav conjunta {
    quietly count if !missing(ee_r_`v')
    local evaluadas = r(N)
    quietly count if ee_r_`v'==1
    local cumple = r(N)
    post `pr' ("`v'") (_N) (`evaluadas') (`cumple') (cond(`evaluadas'>0,100*`cumple'/`evaluadas',.))
}
postclose `pr'
capture noisily export excel id year ee_r_s* ee_r_monprod ee_r_monprec ee_r_eigmax ee_r_concav ee_r_conjunta using "`workbook'", sheet("regularidad_anio") firstrow(variables) replace
restore
preserve
use "`regsum'", clear
list, noobs
capture noisily export excel using "`workbook'", sheet("regularidad_resumen") firstrow(variables) sheetreplace
restore

*---------------------------------------------------------------
* 2. Resumen por modelo: prueba de elasticidad = 1, no de su inversa.
* Usar exactamente las derivadas del dofile principal.
*---------------------------------------------------------------
capture program drop ee_rob_summary
program define ee_rob_summary
    args handler escenario corte
    tempvar ey ec ea ee epd ecd es
    tempvar py sy pc sc pa sa
    quietly predictnl double `py' = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_y1_norm_t] * t), se(`sy')
    quietly predictnl double `pc' = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_y1_norm_t] * t) + (_b[ln_C_norm:ln_z1_norm] + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_z1_norm_t] * t), se(`sc')
    quietly predictnl double `pa' = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_y1_norm_t] * t) + (_b[ln_C_norm:ln_z1_norm] + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_z1_norm_t] * t) + (_b[ln_C_norm:ln_z2_norm] + _b[ln_C_norm:ln_z2_norm_2] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z2_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z2_norm] * ln_p2_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z1_norm + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z2_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_z2_norm_t] * t), se(`sa')
    foreach k in EPD ECD ES {
        local pred "`py'"
        local se "`sy'"
        if "`k'"=="ECD" {
            local pred "`pc'"
            local se "`sc'"
        }
        if "`k'"=="ES" {
            local pred "`pa'"
            local se "`sa'"
        }
        tempvar inds valid
        quietly gen double `inds' = 1/`pred' if `pred'>0 & `pred'<.
        quietly summarize `inds', detail
        local nval = r(N)
        local med = r(p50)
        quietly gen byte `valid' = !missing(`inds',`se') & `se'>0
        quietly count if `valid'
        local ni = r(N)
        quietly count if `valid' & `pred'+`corte'*`se'<1
        local eco = r(N)
        quietly count if `valid' & `pred'-`corte'*`se'>1
        local des = r(N)
        post `handler' ("`escenario'") ("`k'") (_N) (`nval') (`med') (`ni') (`eco') (`ni'-`eco'-`des') (`des') (cond(`ni'>0,100*`des'/`ni',.))
    }
end

postfile `ph' str30 modelo str4 indicador long N validas double mediana long clasificadas economias no_rechazo deseconomias double pct_deseconomias using "`robustsum'", replace
estimates restore modelo_sur
local cbase = invnormal(.975)
if e(df_r)>0 & e(df_r)<. local cbase = invttail(e(df_r),.025)
ee_rob_summary `ph' base `cbase'

* Comparación del modelo sin presión en la misma muestra de estimación.
capture estimates restore modelo_sur_sin_presion
if _rc == 0 {
    local csin = invnormal(.975)
    if e(df_r)>0 & e(df_r)<. local csin = invttail(e(df_r),.025)
    capture noisily ee_rob_summary `ph' sin_presion `csin'
    if _rc display as error "No se pudo calcular el resumen del modelo sin presión."
}
estimates restore modelo_sur

*---------------------------------------------------------------
* 3. Sensibilidad sin SEDAPAL (precios externos y normalización fijos).
preserve
keep if codep != 26
capture noisily `surspec' small dfk
if _rc == 0 {
    local cc = invnormal(.975)
    if e(df_r)>0 & e(df_r)<. local cc = invttail(e(df_r),.025)
    capture noisily ee_rob_summary `ph' sin_sedapal `cc'
}
else display as error "No convergió la estimación sin SEDAPAL."
restore
estimates restore modelo_sur
postclose `ph'
preserve
use "`robustsum'", clear
list, noobs sepby(modelo)
capture noisily export excel using "`workbook'", sheet("sensibilidad") firstrow(variables) sheetreplace
restore
estimates restore modelo_sur
capture program drop ee_rob_summary
display as result "Auditoría terminada. Revise robustez_desagregado.xlsx y auditoria_muestra_desagregado.xlsx."

capture log close ee_rob

