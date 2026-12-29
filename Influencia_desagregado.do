*===================================================================
* INFLUENCIA POR EMPRESA: modelo translog SUR desagregado
* Ejecutar desde EE_desagregado.do. No modifica muestra ni tablas base.
* Reestimaciones leave-one-company-out; se evalúan todas las
* observaciones de la muestra base con las medianas de centrado fijas.
* No es bootstrap ni una regla automática de exclusión de empresas.
*===================================================================
args repo
if "`repo'" == "" local repo "$repo"
if "$EE_INF_FIT" == "" | "$EE_INF_OPTIONS" == "" | "$EE_INF_COSTVARS" == "" {
    display as error "Ejecute EE_desagregado.do para construir modelo y restricciones."
    exit 198
}
estimates restore modelo_sur
assert e(sample) == 1
isid id year

* Declarar las funciones Mata fuera de los programas Stata.
* Un bloque mata: ... end dentro de program define puede cerrar
* prematuramente el programa y dejar sus macros locales sin definir.
capture mata: mata drop ee_inf_concav_m()
capture mata: mata drop ee_inf_mahal_m()
mata:
void ee_inf_concav_m(string scalar gname, string rowvector svars, string scalar outvar)
{
    real matrix g, s, h
    real colvector ev, v
    real scalar i
    g = st_matrix(gname)
    s = st_data(., svars)
    ev = J(rows(s),1,.)
    for (i=1; i<=rows(s); i++) {
        v = s[i,.]'
        if (sum(v:>=.)==0) {
            h = g + v*v' - diag(v)
            ev[i] = max(symeigenvalues(h))
        }
    }
    st_store(., outvar, ev)
}

void ee_inf_mahal_m(string scalar covname, string rowvector rvars, string scalar outvar)
{
    real matrix R, C, U
    R = st_data(., rvars)
    C = st_matrix(covname)
    if (min(symeigenvalues(C))>0) {
        U = R :- mean(R)
        st_store(., outvar, rowsum((U*invsym(C)):*U))
    }
}
end

capture program drop ee_inf_metrics
program define ee_inf_metrics, rclass
    args workbook base
    tempvar ey ec ea tc epd ecd es s1 s2 s3 s4 eig mp ms conc joint
    gen double `ey' = ///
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
    gen double `ec' = ///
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
    gen double `ea' = ///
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
    gen double `tc' = - ( ///
    _b[ln_C_norm:t] ///
  + _b[ln_C_norm:t2] * t ///
  + _b[ln_C_norm:ln_y1_norm_t] * ln_y1_norm ///
  + _b[ln_C_norm:ln_p1_norm_t] * ln_p1_norm ///
  + _b[ln_C_norm:ln_p2_norm_t] * ln_p2_norm ///
  + _b[ln_C_norm:ln_p3_norm_t] * ln_p3_norm ///
  + _b[ln_C_norm:ln_z1_norm_t] * ln_z1_norm ///
  + _b[ln_C_norm:ln_z2_norm_t] * ln_z2_norm ///
)
    gen double `epd' = 1/`ey' if `ey'>0 & `ey'<.
    gen double `ecd' = 1/(`ey'+`ec') if `ey'+`ec'>0 & `ey'+`ec'<.
    gen double `es' = 1/(`ey'+`ec'+`ea') if `ey'+`ec'+`ea'>0 & `ey'+`ec'+`ea'<.
    foreach k in epd ecd es {
        quietly summarize ``k'', detail
        local med_`k' = r(p50)
        local n_`k' = r(N)
        quietly count if ``k'' < 1
        local pct_`k' = cond(`n_`k''>0,100*r(N)/`n_`k'',.)
    }
    quietly summarize `tc', meanonly
    local tcmean = 100*r(mean)
    gen double `s1' = _b[ln_C_norm:ln_p1_norm] + _b[ln_C_norm:ln_p1_norm_2]*ln_p1_norm + _b[ln_C_norm:ln_p1_norm_ln_p2_norm]*ln_p2_norm + _b[ln_C_norm:ln_p1_norm_ln_p3_norm]*ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm]*ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p1_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p1_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p1_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p1_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_p1_norm_t]*t
    gen double `s2' = _b[ln_C_norm:ln_p2_norm] + _b[ln_C_norm:ln_p1_norm_ln_p2_norm]*ln_p1_norm + _b[ln_C_norm:ln_p2_norm_2]*ln_p2_norm + _b[ln_C_norm:ln_p2_norm_ln_p3_norm]*ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm]*ln_y1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p2_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p2_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p2_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p2_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p2_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_p2_norm_t]*t
    gen double `s3' = _b[ln_C_norm:ln_p3_norm] + _b[ln_C_norm:ln_p1_norm_ln_p3_norm]*ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_p3_norm]*ln_p2_norm + _b[ln_C_norm:ln_p3_norm_2]*ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm]*ln_y1_norm + _b[ln_C_norm:ln_p3_norm_ln_z1_norm]*ln_z1_norm + _b[ln_C_norm:ln_p3_norm_ln_z2_norm]*ln_z2_norm + _b[ln_C_norm:ln_p3_norm_ln_z3_norm]*ln_z3_norm + _b[ln_C_norm:ln_p3_norm_ln_z4_norm]*ln_z4_norm + _b[ln_C_norm:ln_p3_norm_ln_z5_norm]*ln_z5_norm + _b[ln_C_norm:ln_p3_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_p3_norm_t]*t
    gen double `s4' = 1-`s1'-`s2'-`s3'
    gen byte `mp' = `ey' >= 0 if !missing(`ey')
    gen byte `ms' = min(`s1',`s2',`s3',`s4') >= -1e-8 if !missing(`s1',`s2',`s3',`s4')
    gen double `eig' = .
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
    mata: ee_inf_concav_m("`G'", ("`s1'","`s2'","`s3'","`s4'"), "`eig'")
    gen byte `conc' = (`eig' <= 1e-8) if !missing(`eig')
    gen byte `joint' = (`mp' & `ms' & `conc') if !missing(`mp',`ms',`conc')


    foreach k in mp ms conc joint {
        quietly summarize ``k'', meanonly
        local pct_`k' = 100*r(mean)
        local n_`k' = r(N)
    }

    * Coeficientes focales y errores estándar: misma normalización.
    local i = 0
    foreach k in ln_y1_norm ln_y1_norm_2 ln_z1_norm ln_z2_norm ln_z6_norm {
        local ++i
        local b`i' = _b[ln_C_norm:`k']
        local se`i' = _se[ln_C_norm:`k']
    }

    * Diagnóstico de residuos SOLO para el modelo principal.
    if "`base'" == "1" {
        tempvar xb
        gen double `xb' = _b[ln_C_norm:_cons]
        foreach x of global EE_INF_COSTVARS {
            quietly replace `xb' = `xb' + _b[ln_C_norm:`x']*`x'
        }
        gen double inf_res_costo = ln_C_norm-`xb'
        gen double inf_res_s1 = S1-`s1'
        gen double inf_res_s2 = S2-`s2'
        gen double inf_res_s3 = S3-`s3'
        gen double inf_mahal2 = .
        * Covarianza empírica centrada de los cuatro residuos.
        * Distancia descriptiva; no prueba formal de exclusión.
        tempname cov
        quietly correlate inf_res_costo inf_res_s1 inf_res_s2 inf_res_s3, covariance
        matrix `cov' = r(C)
        mata: ee_inf_mahal_m("`cov'", ("inf_res_costo","inf_res_s1","inf_res_s2","inf_res_s3"), "inf_mahal2")
        gen byte inf_res_extremo = inf_mahal2 > invchi2(4,.99) if !missing(inf_mahal2)
        export excel id year Siglas inf_res_costo inf_res_s1 inf_res_s2 inf_res_s3 inf_mahal2 inf_res_extremo using "`workbook'", sheet("residuos_anio") firstrow(variables) replace
        bysort id: egen double inf_mahal_media = mean(inf_mahal2)
        bysort id: egen double inf_mahal_max = max(inf_mahal2)
        bysort id: egen double inf_res_extremos = total(inf_res_extremo), missing
        tempvar tag
        egen byte `tag' = tag(id)
        export excel id Siglas inf_mahal_media inf_mahal_max inf_res_extremos if `tag' using "`workbook'", sheet("residuos_ep") firstrow(variables) sheetreplace
        drop inf_res_costo inf_res_s1 inf_res_s2 inf_res_s3 inf_mahal2 inf_res_extremo inf_mahal_media inf_mahal_max inf_res_extremos
    }
    foreach k in epd ecd es {
        return scalar med_`k' = `med_`k''
        return scalar n_`k' = `n_`k''
        return scalar pct_`k' = `pct_`k''
    }
    foreach k in mp ms conc joint {
        return scalar pct_`k' = `pct_`k''
        return scalar n_`k' = `n_`k''
    }
    return scalar tcmean = `tcmean'
    forvalues i=1/5 {
        return scalar b`i' = `b`i''
        return scalar se`i' = `se`i''
    }
end

capture program drop ee_inf_run
program define ee_inf_run
    args repo
    preserve
    estimates restore modelo_sur
    assert e(sample) == 1
    local nref = _N
    local workbook "`c(pwd)'/influencia_desagregado.xlsx"
    tempfile summary fences flags names
    tempname ph pf pa

    * Mantener identificadores y nombres para la salida final.
    keep id Siglas
    bysort id: keep if _n==1
    isid id
    save "`names'", replace
    restore
    preserve
    estimates restore modelo_sur
    assert e(sample)==1
    levelsof id, local(ids)
    local neps : word count `ids'

    * IQR en niveles y logaritmos centrados de la muestra principal.
    * Los límites son descriptivos: no se modifica ni elimina ninguna fila.
    postfile `pf' str32 variable long N extremos double p25 p75 limite_inf limite_sup using "`fences'", replace
    postfile `pa' str32 variable long id year double valor limite_inf limite_sup using "`flags'", replace
    tempvar dep_tasa
    gen double `dep_tasa' = dep/afijo if afijo>0 & afijo<.
    foreach v in y1 cto w1 w2 w3 w4 z1 z2 z3 z4 z5 z6 wacc_real_expectativas `dep_tasa' ln_y1_norm ln_p1_norm ln_p2_norm ln_p3_norm ln_z1_norm ln_z2_norm ln_z3_norm ln_z4_norm ln_z5_norm ln_z6_norm {
        quietly summarize `v', detail
        local N = r(N)
        local q1 = r(p25)
        local q3 = r(p75)
        local low = `q1'-1.5*(`q3'-`q1')
        local high = `q3'+1.5*(`q3'-`q1')
        local vn "`v'"
        if "`v'" == "`dep_tasa'" local vn "tasa_depreciacion"
        local out = .
        if `N'>0 & `q3'>`q1' {
            quietly count if !missing(`v') & (`v'<`low' | `v'>`high')
            local out = r(N)
            forvalues j=1/`nref' {
                if !missing(`v'[`j']) & (`v'[`j']<`low' | `v'[`j']>`high') {
                    post `pa' ("`vn'") (id[`j']) (year[`j']) (`v'[`j']) (`low') (`high')
                }
            }
        }
        post `pf' ("`vn'") (`N') (`out') (`q1') (`q3') (`low') (`high')
    }
    postclose `pf'
    postclose `pa'

    * Modelo base y reestimaciones con todas las restricciones originales.
    * Los regresores NO se recentran al excluir empresas: el punto de
    * expansión y las observaciones evaluadas son los del modelo base.
    postfile `ph' long ep_excl N_fit N_ref rc_fit rc_metric ///
        double med_epd med_ecd med_es n_epd n_ecd n_es ///
        pct_depd pct_decd pct_des tc_media ///
        pct_monprod pct_monprec pct_concav pct_conjunta ///
        n_monprod n_monprec n_concav n_conjunta ///
        b_y b_yy b_z1 b_z2 b_z6 se_y se_yy se_z1 se_z2 se_z6 ///
        using "`summary'", replace
    quietly ee_inf_metrics "`workbook'" 1
    post `ph' (0) (e(N)) (`nref') (0) (0) (r(med_epd)) (r(med_ecd)) (r(med_es)) (r(n_epd)) (r(n_ecd)) (r(n_es)) (r(pct_epd)) (r(pct_ecd)) (r(pct_es)) (r(tcmean)) (r(pct_mp)) (r(pct_ms)) (r(pct_conc)) (r(pct_joint)) (r(n_mp)) (r(n_ms)) (r(n_conc)) (r(n_joint)) (r(b1)) (r(b2)) (r(b3)) (r(b4)) (r(b5)) (r(se1)) (r(se2)) (r(se3)) (r(se4)) (r(se5))

    local done = 0
    foreach ep of local ids {
        local ++done
        display as text "Influencia: `done'/`neps' (se excluye EP `ep')"
        quietly count if id==`ep'
        local esperado = `nref'-r(N)
        capture quietly $EE_INF_FIT if id != `ep', $EE_INF_OPTIONS
        local fitrc = _rc
        local nf = .
        if `fitrc'==0 {
            local nf = e(N)
            if `nf'!=`esperado' local fitrc = 459
            * Algunas versiones de sureg no guardan e(converged).
            tempname cv
            capture scalar `cv' = e(converged)
            if _rc==0 {
                if `cv'==0 local fitrc = 430
            }
        }
        if `fitrc' != 0 {
            post `ph' (`ep') (`nf') (`nref') (`fitrc') (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.)
            continue
        }
        capture quietly ee_inf_metrics "`workbook'" 0
        local metrc = _rc
        if `metrc' != 0 {
            post `ph' (`ep') (`nf') (`nref') (0) (`metrc') (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.) (.)
            continue
        }
        post `ph' (`ep') (`nf') (`nref') (0) (0) (r(med_epd)) (r(med_ecd)) (r(med_es)) (r(n_epd)) (r(n_ecd)) (r(n_es)) (r(pct_epd)) (r(pct_ecd)) (r(pct_es)) (r(tcmean)) (r(pct_mp)) (r(pct_ms)) (r(pct_conc)) (r(pct_joint)) (r(n_mp)) (r(n_ms)) (r(n_conc)) (r(n_joint)) (r(b1)) (r(b2)) (r(b3)) (r(b4)) (r(b5)) (r(se1)) (r(se2)) (r(se3)) (r(se4)) (r(se5))
    }
    postclose `ph'
    estimates restore modelo_sur

    * Hallazgos adicionales en hojas separadas.
    use "`fences'", clear
    export excel using "`workbook'", sheet("iqr_resumen") firstrow(variables) sheetreplace
    use "`flags'", clear
    if _N>0 {
        merge m:1 id using "`names'", keep(master match) nogen
        sort variable id year
        export excel using "`workbook'", sheet("iqr_atipicos") firstrow(variables) sheetreplace
    }
    use "`summary'", clear
    assert _N==`neps'+1
    gen byte evaluado = rc_fit==0 & rc_metric==0
    foreach x in med_epd med_ecd med_es pct_des tc_media pct_concav b_y b_yy b_z1 b_z2 b_z6 {
        quietly summarize `x' if ep_excl==0, meanonly
        gen double delta_`x' = `x'-r(mean) if evaluado
    }
    gen double abs_delta_es = abs(delta_med_es) if evaluado & ep_excl!=0
    gen byte cambia_signo_es = (med_es>1)!=(med_es-delta_med_es>1) if evaluado & ep_excl!=0 & !missing(med_es,delta_med_es)
    rename ep_excl id
    merge m:1 id using "`names'", keep(master match) nogen
    replace Siglas = "Modelo base" if id==0
    label variable pct_des "% ES menor que uno (puntual, no inferencial)"
    label variable pct_depd "% EPD menor que uno (puntual)"
    label variable pct_decd "% ECD menor que uno (puntual)"
    label variable N_ref "N de referencia fija"
    label variable N_fit "N de estimación al excluir EP"
    label variable rc_fit "Código de error de estimación (0: sin error)"
    label variable rc_metric "Código de error del diagnóstico (0: sin error)"
    label variable pct_concav "% con concavidad"
    label variable abs_delta_es "Cambio absoluto en mediana ES"
    label variable tc_media "Cambio tecnico medio (%)"
    gsort -evaluado -abs_delta_es id
    gen int ranking_es = sum(!missing(abs_delta_es)) if !missing(abs_delta_es)
    export excel using "`workbook'", sheet("influencia_ep") firstrow(variables) sheetreplace
    quietly count if id!=0 & evaluado
    display as result "Reestimaciones evaluadas: " r(N) " de `neps'"
    list id Siglas med_epd med_ecd med_es delta_med_es pct_concav rc_fit rc_metric if id!=0, noobs abbreviate(20)

    * Gráfico diagnóstico de las 15 empresas con mayor influencia en ES.
    quietly count if !missing(ranking_es)
    if r(N)>0 {
        graph hbar (asis) abs_delta_es if inrange(ranking_es,1,15), ///
            over(Siglas, sort(1) descending label(labsize(vsmall))) ///
            ytitle("Cambio absoluto en mediana ES") ///
            title("Influencia por empresa") ///
            subtitle("Modelo SUR: exclusión individual; misma muestra de referencia", size(small)) ///
            graphregion(color(white)) name(ee_influencia_es, replace)
        graph export "`c(pwd)'/influencia_escala.png", width(2200) replace
        * Comparar cambios de los tres indicadores para todas las EP evaluadas.
        twoway (scatter delta_med_epd id, msymbol(O) msize(small)) ///
               (scatter delta_med_ecd id, msymbol(T) msize(small)) ///
               (scatter delta_med_es id, msymbol(S) msize(small)) if id!=0 & evaluado, ///
            yline(0, lpattern(dash) lcolor(gs8)) ///
            legend(order(1 "EPD" 2 "ECD" 3 "ES")) ///
            xtitle("Código de empresa excluida") ytitle("Cambio en mediana") ///
            title("Sensibilidad de las economías estimadas") ///
            graphregion(color(white)) name(ee_influencia_economias, replace)
        graph export "`c(pwd)'/influencia_economias.png", width(2200) replace
    }
    restore
    estimates restore modelo_sur
end

* Devolver siempre los resultados principales; una falla no los sustituye.
capture log close ee_inf
capture log using "`c(pwd)'/influencia_desagregado.log", text replace name(ee_inf)
capture noisily ee_inf_run "`repo'"
local rc = _rc
capture log close ee_inf
capture estimates restore modelo_sur
capture program drop ee_inf_run
capture program drop ee_inf_metrics
capture mata: mata drop ee_inf_concav_m()
capture mata: mata drop ee_inf_mahal_m()
if `rc' {
    display as error "Diagnóstico de influencia interrumpido (rc=`rc'). Revise el log."
    exit `rc'
}
display as result "Diagnóstico de influencia finalizado. Revise influencia_desagregado.xlsx."
