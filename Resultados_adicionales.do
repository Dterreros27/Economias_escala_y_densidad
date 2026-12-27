*===================================================================
* RESULTADOS ADICIONALES: heterogeneidad e inferencia puntual
* Utiliza modelo_sur ya estimado. No modifica la muestra ni reestima.
*===================================================================
args repo
if "`repo'" == "" local repo "$repo"
if "`repo'" == "" exit 198
estimates restore modelo_sur
assert e(sample) == 1

local workbook "`c(pwd)'/resultados_adicionales_desagregado.xlsx"
tempfile grupos inferencia tabla_grupos tabla_inferencia
tempname pg pi fh crit
* Pruebas puntuales de la elasticidad de costos = 1; t si hay gl residuales.
scalar `crit' = invnormal(.975)
if e(df_r) > 0 & e(df_r) < . {
    scalar `crit' = invttail(e(df_r), .025)
}

preserve
* Los cortes del benchmarking de Sunass se aplican a z1, en miles.
* Cada EP pertenece al grupo correspondiente a su último año observado.
bysort id (year): gen double ee_conex_ref = z1[_N]
gen byte ee_grupo = 1 if ee_conex_ref < 15
replace ee_grupo = 2 if inrange(ee_conex_ref,15,40) & ee_conex_ref < 40
replace ee_grupo = 3 if inrange(ee_conex_ref,40,100) & ee_conex_ref < 100
replace ee_grupo = 4 if inrange(ee_conex_ref,100,1000) & ee_conex_ref < 1000
replace ee_grupo = 5 if ee_conex_ref >= 1000 & ee_conex_ref < .
assert !missing(ee_grupo)
egen byte ee_tag = tag(id)
gen byte ee_es_mayor = (ES > 1) if !missing(ES)

postfile `pg' str20 grupo long empresas observaciones n_EPD n_ECD n_ES ///
    double med_EPD med_ECD med_ES pct_ES_mayor using "`grupos'", replace
file open `fh' using "`tabla_grupos'", write text replace
file write `fh' (char(92)) "begin{table*}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Economías de densidad y escala según tamaño de empresa}" _n
file write `fh' (char(92)) "label{tab:escala_tamano}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lrrrrrr}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Grupo & EP & Obs. & EPD & ECD & ES & ES " (char(36)) ">1" (char(36)) " (" (char(92)) "%) " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
forvalues g = 1/6 {
    local criterio "ee_grupo == `g'"
    local nombre "Pequeña"
    if `g' == 2 local nombre "Mediana"
    if `g' == 3 local nombre "Grande 2"
    if `g' == 4 local nombre "Grande 1"
    if `g' == 5 local nombre "1000 o más"
    if `g' == 6 local nombre "Total"
    if `g' == 6 local criterio "1"
    quietly count if `criterio'
    local N = r(N)
    if `N' == 0 continue
    quietly count if (`criterio') & ee_tag
    local EP = r(N)
    foreach v in EPD ECD ES {
        quietly summarize `v' if `criterio', detail
        local n_`v' = r(N)
        local m_`v' = r(p50)
    }
    quietly summarize ee_es_mayor if `criterio', meanonly
    local porcentaje = 100*r(mean)
    post `pg' ("`nombre'") (`EP') (`N') (`n_EPD') (`n_ECD') (`n_ES') ///
        (`m_EPD') (`m_ECD') (`m_ES') (`porcentaje')
    file write `fh' "`nombre' & " (`EP') " & " (`N') " & " ///
        (strtrim(string(`m_EPD',"%9.2f"))) " & " (strtrim(string(`m_ECD',"%9.2f"))) " & " ///
        (strtrim(string(`m_ES',"%9.2f"))) " & " (strtrim(string(`porcentaje',"%9.1f"))) " " (char(92)) (char(92)) _n
}
postclose `pg'
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "vspace{1mm}" _n
file write `fh' (char(92)) "begin{minipage}{" (char(92)) "textwidth}" _n
file write `fh' "{" (char(92)) "footnotesize " (char(92)) "textit{Nota:} Medianas por grupo de las observaciones empresa-año. Tamaño según conexiones en el último año observado (miles): menor que 15; de 15 a menos de 40; de 40 a menos de 100; de 100 a menos de 1000; y 1000 o más. El porcentaje se calcula sobre las observaciones con ES válida. Elaboración propia.}" _n
file write `fh' (char(92)) "end{minipage}" _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'

* Inferencia sobre las elasticidades de costos, no sobre sus inversas.
* predictnl usa la covarianza del SUR almacenado; no vuelve a estimarlo.
* Las expresiones reproducen las derivadas de EE_desagregado.do.
predictnl double ee_pred_EPD = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_y1_norm_t] * t), ///
    se(ee_se_EPD)
predictnl double ee_pred_ECD = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_y1_norm_t] * t) + (_b[ln_C_norm:ln_z1_norm] + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm + _b[ln_C_norm:ln_p3_norm_ln_z1_norm] * ln_p3_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_z1_norm_t] * t), ///
    se(ee_se_ECD)
predictnl double ee_pred_ES = (_b[ln_C_norm:ln_y1_norm] + _b[ln_C_norm:ln_y1_norm_2] * ln_y1_norm + _b[ln_C_norm:ln_y1_norm_ln_p1_norm] * ln_p1_norm + _b[ln_C_norm:ln_y1_norm_ln_p2_norm] * ln_p2_norm + _b[ln_C_norm:ln_y1_norm_ln_p3_norm] * ln_p3_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_y1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_y1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_y1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_y1_norm_t] * t) + (_b[ln_C_norm:ln_z1_norm] + _b[ln_C_norm:ln_z1_norm_2] * ln_z1_norm + _b[ln_C_norm:ln_y1_norm_ln_z1_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z1_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z1_norm] * ln_p2_norm + _b[ln_C_norm:ln_p3_norm_ln_z1_norm] * ln_p3_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z2_norm + _b[ln_C_norm:ln_z1_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z1_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z1_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z1_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_z1_norm_t] * t) + (_b[ln_C_norm:ln_z2_norm] + _b[ln_C_norm:ln_z2_norm_2] * ln_z2_norm + _b[ln_C_norm:ln_y1_norm_ln_z2_norm] * ln_y1_norm + _b[ln_C_norm:ln_p1_norm_ln_z2_norm] * ln_p1_norm + _b[ln_C_norm:ln_p2_norm_ln_z2_norm] * ln_p2_norm + _b[ln_C_norm:ln_p3_norm_ln_z2_norm] * ln_p3_norm + _b[ln_C_norm:ln_z1_norm_ln_z2_norm] * ln_z1_norm + _b[ln_C_norm:ln_z2_norm_ln_z3_norm] * ln_z3_norm + _b[ln_C_norm:ln_z2_norm_ln_z4_norm] * ln_z4_norm + _b[ln_C_norm:ln_z2_norm_ln_z5_norm] * ln_z5_norm + _b[ln_C_norm:ln_z2_norm_ln_z6_norm]*ln_z6_norm + _b[ln_C_norm:ln_z2_norm_t] * t), ///
    se(ee_se_ES)

postfile `pi' str4 indicador long N economias no_rechazo deseconomias no_clasif ///
    double pct_economias pct_no_rechazo pct_deseconomias using "`inferencia'", replace
file open `fh' using "`tabla_inferencia'", write text replace
file write `fh' (char(92)) "begin{table*}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Inferencia estadística sobre economías de densidad y escala}" _n
file write `fh' (char(92)) "label{tab:inferencia_economias}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lccccc}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Indicador & Economías & No rechazo & Deseconomías & No clasificadas & N " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
foreach v in EPD ECD ES {
    local esperado "elas_costo_y"
    if "`v'" == "ECD" local esperado "suma_elast_ECD"
    if "`v'" == "ES" local esperado "suma_elast_ES"
    assert abs(ee_pred_`v' - `esperado') < 1e-5*(1+abs(`esperado')) if !missing(`esperado')
    gen byte ee_clase_`v' = .
    replace ee_clase_`v' = 2 if !missing(`v',ee_pred_`v',ee_se_`v') & ee_se_`v' > 0
    replace ee_clase_`v' = 1 if ee_clase_`v' == 2 & ee_pred_`v' + `crit'*ee_se_`v' < 1
    replace ee_clase_`v' = 3 if ee_clase_`v' == 2 & ee_pred_`v' - `crit'*ee_se_`v' > 1
    quietly count
    local N = r(N)
    forvalues j = 1/3 {
        quietly count if ee_clase_`v' == `j'
        local n`j' = r(N)
    }
    quietly count if missing(ee_clase_`v')
    local n4 = r(N)
    local nv = `N' - `n4'
    local p1 = cond(`nv'>0,100*`n1'/`nv',.)
    local p2 = cond(`nv'>0,100*`n2'/`nv',.)
    local p3 = cond(`nv'>0,100*`n3'/`nv',.)
    post `pi' ("`v'") (`N') (`n1') (`n2') (`n3') (`n4') (`p1') (`p2') (`p3')
    file write `fh' "`v' & " (`n1') " (" (strtrim(string(`p1',"%9.1f"))) ") & " ///
        (`n2') " (" (strtrim(string(`p2',"%9.1f"))) ") & " ///
        (`n3') " (" (strtrim(string(`p3',"%9.1f"))) ") & " (`n4') " & " (`N') " " (char(92)) (char(92)) _n
}
postclose `pi'
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "vspace{1mm}" _n
file write `fh' (char(92)) "begin{minipage}{" (char(92)) "textwidth}" _n
file write `fh' "{" (char(92)) "footnotesize " (char(92)) "textit{Nota:} Frecuencias y porcentajes entre paréntesis sobre observaciones clasificadas. Pruebas bilaterales puntuales al 5" (char(92)) "% de igualdad a uno de la elasticidad de costos correspondiente, con la covarianza del SUR; sin ajuste por pruebas múltiples. No rechazo no implica rendimientos constantes. Las observaciones con indicador inválido o error estándar no positivo o perdido no se clasifican. Elaboración propia.}" _n
file write `fh' (char(92)) "end{minipage}" _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'
* Base de auditoría: resultados y errores estándar empresa-año.
capture noisily export excel id year ee_grupo ee_conex_ref EPD ECD ES ///
    ee_pred_EPD ee_pred_ECD ee_pred_ES ee_se_EPD ee_se_ECD ee_se_ES ///
    ee_clase_EPD ee_clase_ECD ee_clase_ES using "`workbook'", ///
    sheet("empresa_anio") firstrow(variables) replace
if _rc display as error "No se pudo guardar el Excel de auditoría; revise si está abierto."
restore

copy "`tabla_grupos'" "`repo'/Tablas/escala_tamano.tex", replace
copy "`tabla_inferencia'" "`repo'/Tablas/inferencia_economias.tex", replace

preserve
use "`grupos'", clear
capture noisily export excel using "`workbook'", sheet("grupos") firstrow(variables) sheetreplace
if _rc display as error "No se pudo guardar la hoja grupos."
use "`inferencia'", clear
capture noisily export excel using "`workbook'", sheet("inferencia") firstrow(variables) sheetreplace
if _rc display as error "No se pudo guardar la hoja inferencia."
restore

* Tabla integrada del artículo. Las tres salidas originales se conservan
* como respaldos; no se recalculan los indicadores ni las pruebas.
capture confirm matrix EE_SCALE
if _rc exit 498
assert rowsof(EE_SCALE)==3 & colsof(EE_SCALE)==6
tempfile tabla_integrada
preserve
use "`inferencia'", clear
assert _N==3
assert indicador[1]=="EPD" & indicador[2]=="ECD" & indicador[3]=="ES"
file open `fh' using "`tabla_integrada'", write text replace
file write `fh' (char(92)) "begin{table*}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "footnotesize" _n
file write `fh' (char(92)) "setlength{" (char(92)) "tabcolsep}{3pt}" _n
file write `fh' (char(92)) "caption{Economías de densidad de producción, densidad de clientes y escala}" _n
file write `fh' (char(92)) "label{tab:escala}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lrrrrrrrrrr@{}}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "multicolumn{11}{l}{" (char(92)) "textbf{Panel A. Distribución e inferencia estadística}} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Indicador & P10 & P25 & P50 & P75 & P90 & Economías & No rechazo & Deseconomías & No clas. & N " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
forvalues i = 1/3 {
    file write `fh' (indicador[`i'])
    forvalues j = 2/6 {
        file write `fh' " & " (strtrim(string(el(EE_SCALE,`i',`j'),"%9.2f")))
    }
    file write `fh' " & " (economias[`i']) " (" (strtrim(string(pct_economias[`i'],"%9.1f"))) ") & " ///
        (no_rechazo[`i']) " (" (strtrim(string(pct_no_rechazo[`i'],"%9.1f"))) ") & " ///
        (deseconomias[`i']) " (" (strtrim(string(pct_deseconomias[`i'],"%9.1f"))) ") & " ///
        (no_clasif[`i']) " & " (N[`i']) " " (char(92)) (char(92)) _n
}
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' _n
file write `fh' (char(92)) "vspace{2mm}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lrrrrrr@{}}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "multicolumn{7}{l}{" (char(92)) "textbf{Panel B. Medianas según tamaño de empresa}} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Grupo & EP & Obs. & EPD & ECD & ES & ES " (char(36)) ">1" (char(36)) " (" (char(92)) "%) " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
use "`grupos'", clear
forvalues i = 1/`=_N' {
    file write `fh' (grupo[`i']) " & " (empresas[`i']) " & " (observaciones[`i']) " & " ///
        (strtrim(string(med_EPD[`i'],"%9.2f"))) " & " (strtrim(string(med_ECD[`i'],"%9.2f"))) " & " ///
        (strtrim(string(med_ES[`i'],"%9.2f"))) " & " (strtrim(string(pct_ES_mayor[`i'],"%9.1f"))) " " (char(92)) (char(92)) _n
}
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "vspace{1mm}" _n
file write `fh' (char(92)) "begin{minipage}{" (char(92)) "textwidth}" _n
file write `fh' (char(92)) "raggedright" _n
file write `fh' "{" (char(92)) "footnotesize " (char(92)) "textit{Nota:} Panel A: observaciones válidas para los percentiles: EPD = " (strtrim(string(el(EE_SCALE,1,1),"%9.0f"))) ", ECD = " (strtrim(string(el(EE_SCALE,2,1),"%9.0f"))) ", ES = " (strtrim(string(el(EE_SCALE,3,1),"%9.0f"))) ". Las frecuencias de las pruebas incluyen porcentajes entre paréntesis sobre observaciones clasificadas. Pruebas bilaterales puntuales al 5" (char(92)) "% de igualdad a uno de la elasticidad de costos correspondiente, con la covarianza del SUR y sin ajuste por pruebas múltiples. No rechazo no implica rendimientos constantes. No clas.: observaciones con indicador inválido o error estándar no positivo o perdido. Panel B: medianas de las observaciones empresa-año. Tamaño según conexiones en el último año observado (miles): menor que 15; de 15 a menos de 40; de 40 a menos de 100; de 100 a menos de 1000; y 1000 o más. El porcentaje de ES superior a uno es descriptivo y se calcula sobre las observaciones con ES válida. Elaboración propia.}" _n
file write `fh' (char(92)) "end{minipage}" _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'
restore
copy "`tabla_integrada'" "`repo'/Tablas/economias_integradas.tex", replace
estimates restore modelo_sur
display as result "Se actualizaron la tabla integrada y las tablas adicionales."
