*===================================================================
* EXPORTAR GRÁFICOS: resultados SUR existentes, sin repetir estimaciones
* PDF vectorial para LaTeX, PNG compatible y Excel local de respaldo.
*===================================================================
args repo
if "`repo'" == "" local repo "$repo"
if "`repo'" == "" exit 198
estimates restore modelo_sur
assert e(sample) == 1
local workbook "`c(pwd)'/datos_graficos_desagregado.xlsx"

* Figura existente: mediana anual de ES, con intervalo intercuartílico.
* Se calculan una sola vez las estadísticas anuales, también para Excel.
preserve
collapse (count) N_EPD=EPD N_ECD=ECD N_ES=ES ///
    (p50) EPD_mediana=EPD ECD_mediana=ECD ES_p50=ES ///
    (p25) EPD_p25=EPD ECD_p25=ECD ES_p25=ES ///
    (p75) EPD_p75=EPD ECD_p75=ECD ES_p75=ES, by(year)
sort year
list, sep(0)
assert ES_p25 <= ES_p50 & ES_p50 <= ES_p75 if !missing(ES_p25,ES_p50,ES_p75)
twoway (rarea ES_p75 ES_p25 year, fcolor(gs12) lcolor(gs12) lwidth(none)) ///
    (connected ES_p50 year, lcolor(navy) mcolor(navy) msymbol(O) msize(small)), ///
    yscale(range(1.01)) ylabel(, format(%4.2f) angle(horizontal)) ///
    yline(1, lcolor(maroon) lpattern(dash)) ///
    xlabel(2013(2)2023) xtitle("Año") ytitle("Economías de escala") ///
    legend(order(2 "Mediana" 1 "P25-P75") rows(1) size(small)) ///
    graphregion(color(white)) plotregion(color(white)) scheme(s2color) ///
    name(ee_es_evol, replace)
graph export "`repo'/Imagen/es_evol.png", width(2000) replace
graph export "`repo'/Imagen/es_evol.pdf", replace
* Panel de evolución: una escala vertical por indicador y franja P25-P75.
foreach indicador in EPD ECD ES {
    local mediana "`indicador'_mediana"
    local titulo "(a) Densidad de producción"
    if "`indicador'" == "ECD" local titulo "(b) Densidad de clientes"
    if "`indicador'" == "ES" {
        local mediana "ES_p50"
        local titulo "(c) Economías de escala"
    }
    assert `indicador'_p25 <= `mediana' & `mediana' <= `indicador'_p75 ///
        if !missing(`indicador'_p25,`mediana',`indicador'_p75)
    twoway (rarea `indicador'_p75 `indicador'_p25 year, fcolor(gs12) lcolor(gs12) lwidth(none)) ///
        (connected `mediana' year, lcolor(navy) mcolor(navy) msymbol(O) msize(small)), ///
        yscale(range(1)) ylabel(, format(%5.2f) angle(horizontal) labsize(small)) ///
        yline(1, lcolor(maroon) lpattern(dash)) ///
        xlabel(2013 2016 2019 2023, labsize(small)) xtitle("Año", size(small)) ///
        ytitle("`indicador'", size(small)) title("`titulo'", size(medsmall)) ///
        legend(off) graphregion(color(white)) plotregion(color(white)) ///
        scheme(s2color) name(ee_anual_`indicador', replace)
}
graph combine ee_anual_EPD ee_anual_ECD ee_anual_ES, cols(3) xcommon ///
    xsize(10) ysize(3.5) graphregion(color(white)) imargin(1 1 1 1) ///
    scheme(s2color) name(ee_panel_anual, replace)
graph export "`repo'/Imagen/economias_evol.png", width(3000) replace
graph export "`repo'/Imagen/economias_evol.pdf", replace
capture noisily export excel using "`workbook'", sheet("escala_anual") firstrow(variables) replace
if _rc display as error "No se pudo guardar Excel de gráficos; revise si está abierto."
restore

* Figura existente: cambio tecnológico. Los índices se expresan en %.
preserve
collapse (mean) TC T1 T2 T3, by(year)
sort year
foreach v in TC T1 T2 T3 {
    replace `v' = 100*`v'
}
format TC T1 T2 T3 %9.3f
list year TC T1 T2 T3, noobs sep(0)
twoway (line TC year, lcolor(black) lwidth(medthick)) ///
    (line T1 year, lcolor(navy) lpattern(dash)) ///
    (line T2 year, lcolor(maroon) lpattern(dot)) ///
    (line T3 year, lcolor(forest_green) lpattern(dash_dot)), ///
    yline(0, lcolor(gs10) lpattern(shortdash)) ///
    xlabel(2013(2)2023) xtitle("Año") ytitle("Cambio tecnológico (%)") ///
    legend(order(1 "Total" 2 "Neutral" 3 "No neutral" 4 "Estructura") rows(2) size(small)) ///
    graphregion(color(white)) plotregion(color(white)) scheme(s2color) ///
    name(ee_cambio_tec, replace)
graph export "`repo'/Imagen/cambio_tec.png", width(2000) replace
graph export "`repo'/Imagen/cambio_tec.pdf", replace
capture noisily export excel using "`workbook'", sheet("cambio_tecnologico_pct") firstrow(variables) sheetreplace
if _rc display as error "No se pudo guardar Excel del cambio tecnológico."
restore

* Nuevo: dispersion de ES y tamaño (todas las observaciones empresa-año).
preserve
keep id year z1 y1 z2 EPD ECD ES
twoway (scatter ES z1 if z1>0 & z1<., msymbol(O) msize(vsmall) mcolor(navy%50)), ///
    xscale(log) xlabel(1 10 100 1000, format(%9.0g)) ///
    yline(1, lcolor(maroon) lpattern(dash)) ///
    xtitle("Conexiones (miles, escala logarítmica)") ytitle("Economías de escala") ///
    legend(off) graphregion(color(white)) plotregion(color(white)) ///
    scheme(s2color) name(ee_es_conexiones, replace)
graph export "`repo'/Imagen/es_conexiones.png", width(2000) replace
graph export "`repo'/Imagen/es_conexiones.pdf", replace
* Paneles comparables de dispersión: muestra SUR y eje X común dentro
* de cada figura; se omiten valores no válidos de cada indicador.
* Las escalas verticales se adaptan a cada indicador.
* No se simulan cambios de tamaño ni se reestiman las elasticidades.
foreach eje in conexiones volumen {
    local xvar "z1"
    local xtitulo "Conexiones (miles)"
    if "`eje'" == "volumen" {
        local xvar "y1"
        local xtitulo "Volumen producido (mill. m{sup:3})"
    }
    quietly summarize `xvar' if `xvar'>0 & `xvar'<., meanonly
    local n_x = r(N)
    local xmin = r(min)
    local xmax = r(max)
    assert `n_x'>0
    local ticks ""
    foreach tick in .01 .1 1 10 100 1000 10000 {
        if inrange(`tick',`xmin',`xmax') local ticks "`ticks' `tick'"
    }
    if "`ticks'" == "" local ticks "`xmin' `xmax'"
    foreach indicador in EPD ECD ES {
        local titulo "(a) Densidad de producción"
        if "`indicador'" == "ECD" local titulo "(b) Densidad de clientes"
        if "`indicador'" == "ES" local titulo "(c) Economías de escala"
        quietly count if `xvar'>0 & `xvar'<. & !missing(`indicador')
        assert r(N)>0
        twoway (scatter `indicador' `xvar' if `xvar'>0 & `xvar'<. & !missing(`indicador'), ///
            msymbol(O) msize(vsmall) mcolor(navy%50)), ///
            xscale(log range(`xmin' `xmax')) xlabel(`ticks', format(%9.0g) labsize(small)) ///
            yscale(range(1)) ylabel(, format(%5.2f) angle(horizontal) labsize(small)) ///
            yline(1, lcolor(maroon) lpattern(dash)) ///
            xtitle("`xtitulo'", size(small)) ytitle("`indicador'", size(small)) ///
            title("`titulo'", size(medsmall)) legend(off) ///
            graphregion(color(white)) plotregion(color(white)) scheme(s2color) ///
            name(ee_`indicador'_`eje', replace)
    }
    graph combine ee_EPD_`eje' ee_ECD_`eje' ee_ES_`eje', cols(3) xcommon ///
        xsize(10) ysize(3.5) graphregion(color(white)) imargin(1 1 1 1) ///
        scheme(s2color) name(ee_panel_`eje', replace)
    graph export "`repo'/Imagen/economias_`eje'.png", width(3000) replace
    graph export "`repo'/Imagen/economias_`eje'.pdf", replace
}
capture noisily export excel using "`workbook'", sheet("empresa_anio") firstrow(variables) sheetreplace
if _rc display as error "No se pudo guardar Excel empresa-año."
restore

* Nueva figura: trayectorias de costo medio relativo, no simulación de fusiones.
* En el punto de referencia los logaritmos normalizados son cero y t=0.
* Los demás precios y controles permanecen fijos; el intercepto y el
* nivel del costo se cancelan al calcular el cociente CM(lambda)/CM(1).
* Se limita lambda a la intersección de rangos marginales observados
* de volumen, conexiones y área; ello no garantiza soporte conjunto.
estimates restore modelo_sur
tempname ay ac ae by bc be q0 low high
scalar `ay' = _b[ln_C_norm:ln_y1_norm]
scalar `ac' = `ay' + _b[ln_C_norm:ln_z1_norm]
scalar `ae' = `ac' + _b[ln_C_norm:ln_z2_norm]
scalar `by' = _b[ln_C_norm:ln_y1_norm_2]
scalar `bc' = `by' + _b[ln_C_norm:ln_z1_norm_2] + 2*_b[ln_C_norm:ln_y1_norm_ln_z1_norm]
scalar `be' = `bc' + _b[ln_C_norm:ln_z2_norm_2] + ///
    2*(_b[ln_C_norm:ln_y1_norm_ln_z2_norm] + _b[ln_C_norm:ln_z1_norm_ln_z2_norm])
quietly summarize ln_y1, detail
scalar `q0' = exp(r(p50))
quietly summarize ln_y1_norm, meanonly
scalar `low' = r(min)
scalar `high' = r(max)
foreach v in ln_z1_norm ln_z2_norm {
    quietly summarize `v', meanonly
    scalar `low' = max(`low',r(min))
    scalar `high' = min(`high',r(max))
}
assert `low' < 0 & `high' > 0

preserve
clear
set obs 201
gen double ln_lambda = `low' + (`high'-`low')*(_n-1)/(_N-1)
* Incluir exactamente el punto de referencia en la rejilla.
set obs 202
replace ln_lambda = 0 in 202
sort ln_lambda
gen double lambda = exp(ln_lambda)
gen double volumen = `q0'*lambda
gen double CM_EPD = 100*exp((`ay'-1)*ln_lambda + .5*`by'*ln_lambda^2)
gen double CM_ECD = 100*exp((`ac'-1)*ln_lambda + .5*`bc'*ln_lambda^2)
gen double CM_ES = 100*exp((`ae'-1)*ln_lambda + .5*`be'*ln_lambda^2)
gen double eps_EPD = `ay' + `by'*ln_lambda
gen double eps_ECD = `ac' + `bc'*ln_lambda
gen double eps_ES = `ae' + `be'*ln_lambda
gen double EPD = 1/eps_EPD if eps_EPD>0 & eps_EPD<.
gen double ECD = 1/eps_ECD if eps_ECD>0 & eps_ECD<.
gen double ES = 1/eps_ES if eps_ES>0 & eps_ES<.
assert abs(CM_EPD-100)<1e-8 & abs(CM_ECD-100)<1e-8 & abs(CM_ES-100)<1e-8 if ln_lambda==0
quietly summarize volumen, meanonly
local vmin = r(min)
local vmax = r(max)
local qref = scalar(`q0')
local ticks ""
foreach tick in .01 .03 .1 .3 1 3 10 30 100 300 1000 3000 10000 {
    if inrange(`tick',`vmin',`vmax') local ticks "`ticks' `tick'"
}
if "`ticks'" == "" local ticks "`qref'"
twoway (line CM_EPD volumen, lcolor(navy) lpattern(solid)) ///
    (line CM_ECD volumen, lcolor(forest_green) lpattern(dash)) ///
    (line CM_ES volumen, lcolor(maroon) lpattern(dot) lwidth(medthick)), ///
    xscale(log) xlabel(`ticks', format(%9.0g) labsize(small)) ///
    xline(`qref', lcolor(gs10) lpattern(shortdash)) ///
    yline(100, lcolor(gs10) lpattern(shortdash)) ylabel(, angle(horizontal)) ///
    xtitle("Volumen producido (mill. m{sup:3}, escala logarítmica)") ///
    ytitle("Costo medio relativo (referencia = 100)") ///
    legend(order(1 "Densidad de producción" 2 "Densidad de clientes" 3 "Escala") ///
        rows(3) size(small)) graphregion(color(white)) plotregion(color(white)) ///
    scheme(s2color) name(ee_costo_trayectorias, replace)
graph export "`repo'/Imagen/costo_trayectorias.png", width(2000) replace
graph export "`repo'/Imagen/costo_trayectorias.pdf", replace
capture noisily export excel using "`workbook'", sheet("trayectorias") firstrow(variables) sheetreplace
if _rc display as error "No se pudo guardar Excel de trayectorias."
restore

estimates restore modelo_sur
display as result "Se actualizaron las siete figuras PDF/PNG en `repo'/Imagen."
