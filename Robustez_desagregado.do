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
gen double ee_r_s1 = _b[ln_C_norm:ln_p1_norm] + _b[ln_C_norm:ln_p1_norm_2]*ln_p1_norm + _b[ln_C_norm:ln_p1_norm_ln_p2_norm]*ln_p2_norm + _b[ln_C_norm:ln_p1_norm_ln_p3_norm]*ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm]*ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p1_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p1_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p1_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p1_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p1_norm_t]*t
gen double ee_r_s2 = _b[ln_C_norm:ln_p2_norm] + _b[ln_C_norm:ln_p1_norm_ln_p2_norm]*ln_p1_norm + _b[ln_C_norm:ln_p2_norm_2]*ln_p2_norm + _b[ln_C_norm:ln_p2_norm_ln_p3_norm]*ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm]*ln_y1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p2_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p2_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p2_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p2_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p2_norm_t]*t
gen double ee_r_s3 = _b[ln_C_norm:ln_p3_norm] + _b[ln_C_norm:ln_p1_norm_ln_p3_norm]*ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_p3_norm]*ln_p2_norm + _b[ln_C_norm:ln_p3_norm_2]*ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm]*ln_y1_norm + _b[ln_C_norm:ln_p3_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p3_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p3_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p3_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p3_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p3_norm_t]*t
gen double ee_r_s4 = 1-ee_r_s1-ee_r_s2-ee_r_s3
gen byte ee_r_monprod = elas_costo_y >= 0 if !missing(elas_costo_y)
gen byte ee_r_monprec = (min(ee_r_s1,ee_r_s2,ee_r_s3,ee_r_s4) >= -1e-8) if !missing(ee_r_s1,ee_r_s2,ee_r_s3,ee_r_s4)
gen double ee_r_eigmax = .
tempname G
matrix `G' = J(4,4,0)
forvalues i=1/3 {
    forvalues j=`i'/3 {
        local term "ln_p`i'_norm_ln_p`j'_norm"
        if `i'==`j' local term "ln_p`i'_norm_2"
        matrix `G'[`i',`j'] = _b[ln_C_norm:`term']
        matrix `G'[`j',`i'] = `G'[`i',`j']
    }
}
forvalues i=1/3 {
    matrix `G'[`i',4] = -`G'[`i',1]-`G'[`i',2]-`G'[`i',3]
    matrix `G'[4,`i'] = `G'[`i',4]
}
matrix `G'[4,4] = -`G'[4,1]-`G'[4,2]-`G'[4,3]
mata:
    ee_g = st_matrix("`G'")
    ee_s = st_data(., ("ee_r_s1","ee_r_s2","ee_r_s3","ee_r_s4"))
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
    quietly predictnl double `py' = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_t] * t), se(`sy')
    quietly predictnl double `pc' = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_t] * t) + (_b[ln_C_norm:ln_z1_norm] + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm + _b[ln_C_norm:ln_p3_norm_ln_z1_norm] * ln_p3_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z1_norm_t] * t), se(`sc')
    quietly predictnl double `pa' = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_t] * t) + (_b[ln_C_norm:ln_z1_norm] + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm + _b[ln_C_norm:ln_p3_norm_ln_z1_norm] * ln_p3_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z1_norm_t] * t) + (_b[ln_C_norm:ln_z2_norm] + _b[ln_C_norm:ln_z2_norm_2] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z2_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z2_norm] * ln_p2_norm + _b[ln_C_norm:ln_p3_norm_ln_z2_norm] * ln_p3_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z1_norm + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z2_norm_t] * t), se(`sa')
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

*---------------------------------------------------------------
* 3. Inferencia agrupada por empresa. Si la versión de Stata no
* acepta la VCE agrupada en sureg, intentar bootstrap por panel.
*---------------------------------------------------------------
preserve
tempvar tag
egen byte `tag' = tag(id)
quietly count if `tag'
local Gp = r(N)
capture noisily `surspec' vce(cluster id)
local cluster_ok = (_rc==0)
if `cluster_ok' {
    if "`e(clustvar)'"!="id" local cluster_ok = 0
}
if `cluster_ok' {
    capture noisily ee_rob_summary `ph' cluster_ep `=invttail(`Gp'-1,.025)'
    if _rc display as error "No fue posible calcular el resumen agrupado."
}
else {
    display as text "VCE agrupada no disponible o falló; se intenta bootstrap por EP."
    * Las transformaciones iniciales se mantienen; se remuestrean paneles completos.
    xtset, clear
    tempvar bs_ep
    local breps 499
    if "$EE_BOOT_REPS" != "" local breps = real("$EE_BOOT_REPS")
    capture noisily bootstrap _b, reps(`breps') seed(20261223) cluster(id) idcluster(`bs_ep') nodots: `surspec'
    if _rc==0 {
        capture noisily ee_rob_summary `ph' bootstrap_ep `=invnormal(.975)'
        if _rc display as error "No fue posible calcular el resumen bootstrap."
    }
    else display as error "No se obtuvo covarianza bootstrap; revise el log."
}
restore
estimates restore modelo_sur

*---------------------------------------------------------------
* 4. Sensibilidad de las aproximaciones de precios.
* Costos totales y participaciones observadas no se modifican.
* Reestimar el modelo base en la muestra común cuando cambia N.
* Los escenarios usan covarianza SUR convencional para comparación;
* no constituyen instrumentos ni resuelven por sí solos endogeneidad.
*---------------------------------------------------------------
foreach escenario in facturado_aprox rezago region_anio_loo {
    preserve
    tempvar a3 a4
    if "`escenario'"=="facturado_aprox" {
        * cnf está expresada en porcentaje; volumen facturado aproximado.
        gen double `a3' = w3/(1-z5/100) if inrange(z5,0,99.9999)
        gen double `a4' = w4/(1-z5/100) if inrange(z5,0,99.9999)
    }
    if "`escenario'"=="rezago" {
        bysort id (year): gen double `a3' = w3[_n-1] if year==year[_n-1]+1
        bysort id (year): gen double `a4' = w4[_n-1] if year==year[_n-1]+1
    }
    if "`escenario'"=="region_anio_loo" {
        tempvar suma3 suma4 naux
        bysort region year: egen double `suma3' = total(w3)
        bysort region year: egen double `suma4' = total(w4)
        bysort region year: gen long `naux' = _N
        gen double `a3' = (`suma3'-w3)/(`naux'-1) if `naux'>1 & inlist(region,1,2,3)
        gen double `a4' = (`suma4'-w4)/(`naux'-1) if `naux'>1 & inlist(region,1,2,3)
    }
    keep if !missing(`a3',`a4') & `a3'>0 & `a4'>0
    if _N < 100 {
        display as error "Muestra insuficiente para `escenario'."
        restore
        continue
    }
    if _N != `nbase' {
        capture noisily `surspec' small dfk
        if _rc {
            display as error "No se pudo estimar base comparable para `escenario'."
            restore
            estimates restore modelo_sur
            continue
        }
        local cc = invnormal(.975)
        if e(df_r)>0 & e(df_r)<. local cc = invttail(e(df_r),.025)
        capture noisily ee_rob_summary `ph' base_`escenario' `cc'
    }
    replace w3 = `a3'
    replace w4 = `a4'
    replace ln_C_norm = ln(cto/w4)
    forvalues i=1/3 {
        replace p`i' = w`i'/w4
        replace ln_p`i' = ln(p`i')
        quietly summarize ln_p`i', detail
        replace ln_p`i'_norm = ln_p`i'-r(p50)
        replace ln_p`i'_norm_2 = 0.5*ln_p`i'_norm^2
        replace ln_y1_norm_ln_p`i'_norm = ln_y1_norm*ln_p`i'_norm
        replace ln_p`i'_norm_t = ln_p`i'_norm*t
        forvalues l=1/5 {
            replace ln_p`i'_norm_ln_z`l'_norm = ln_p`i'_norm*ln_z`l'_norm
        }
    }
    replace ln_p1_norm_ln_p2_norm = ln_p1_norm*ln_p2_norm
    replace ln_p1_norm_ln_p3_norm = ln_p1_norm*ln_p3_norm
    replace ln_p2_norm_ln_p3_norm = ln_p2_norm*ln_p3_norm
    capture noisily `surspec' small dfk
    if _rc==0 {
        local cc = invnormal(.975)
        if e(df_r)>0 & e(df_r)<. local cc = invttail(e(df_r),.025)
        capture noisily ee_rob_summary `ph' `escenario' `cc'
        if _rc display as error "No se pudo calcular el resumen para `escenario'."
    }
    else display as error "No convergió la estimación para `escenario'."
    restore
    estimates restore modelo_sur
}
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
