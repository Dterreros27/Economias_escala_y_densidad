*===================================================================
* EXPORTAR GRÁFICOS: resultados SUR existentes, sin repetir estimaciones
* PDF vectorial para LaTeX, PNG compatible y Excel local de respaldo.
*===================================================================
args repo
if "`repo'" == "" local repo "$repo"
if "`repo'" == "" exit 198
estimates restore modelo_sur
assert e(sample) == 1

* Etiquetas de año en función del período efectivamente estimado.
quietly summarize year, meanonly
local primer_anio = r(min)
local ultimo_anio = r(max)
local marcas_anio ""
forvalues aa = `primer_anio'(3)`ultimo_anio' {
    local marcas_anio "`marcas_anio' `aa'"
}
if mod(`ultimo_anio'-`primer_anio', 3) != 0 local marcas_anio "`marcas_anio' `ultimo_anio'"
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
    xlabel(`marcas_anio') xtitle("Año") ytitle("Economías de escala") ///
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
        xlabel(`marcas_anio', labsize(small)) xtitle("Año", size(small)) ///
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
    xlabel(`marcas_anio') xtitle("Año") ytitle("Cambio tecnológico (%)") ///
    legend(order(1 "Total" 2 "Neutral" 3 "No neutral" 4 "Estructura") rows(2) size(small)) ///
    graphregion(color(white)) plotregion(color(white)) scheme(s2color) ///
    name(ee_cambio_tec, replace)
graph export "`repo'/Imagen/cambio_tec.png", width(2000) replace
graph export "`repo'/Imagen/cambio_tec.pdf", replace
capture noisily export excel using "`workbook'", sheet("cambio_tecnologico_pct") firstrow(variables) sheetreplace
if _rc display as error "No se pudo guardar Excel del cambio tecnológico."
restore

* Dispersión de los indicadores según tamaño (observaciones empresa-año).
preserve
keep id year z1 y1 z2 EPD ECD ES
* Transformar explícitamente los ejes: evita la interacción de
* xscale(log) con graph combine, sin modificar las variables del modelo.
tempvar log_conex log_vol log_epd
gen double `log_conex' = log10(z1) if z1>0 & z1<.
gen double `log_vol' = log10(y1) if y1>0 & y1<.
assert EPD>0 if !missing(EPD)
gen double `log_epd' = log10(EPD) if !missing(EPD)

* Etiquetas en unidades originales; las coordenadas están en log10.
local ticks_conex `"0.47712125472 "3" 1 "10" 2 "100" 3 "1000""'
local ticks_vol `"-0.30102999566 "0.5" 0 "1" 1 "10" 2 "100" 3 "1000""'
local ticks_epd `"0 "1" 0.30102999566 "2" 0.69897000434 "5" 1 "10" 1.30102999566 "20""'

quietly summarize `log_conex', meanonly
local cmin = r(min)
local cmax = r(max)
assert r(N)>0

twoway (scatter ES `log_conex' if !missing(ES,`log_conex'), ///
    msymbol(O) msize(small) mcolor(navy%45)), ///
    xscale(range(`cmin' `cmax')) xlabel(`ticks_conex', labsize(medium)) ///
    yline(1, lcolor(maroon) lpattern(dash)) ///
    xtitle("Conexiones (miles, escala logarítmica)") ytitle("Economías de escala") ///
    legend(off) graphregion(color(white)) plotregion(color(white)) ///
    scheme(s2color) name(ee_es_conexiones, replace)
graph export "`repo'/Imagen/es_conexiones.png", width(2000) replace
graph export "`repo'/Imagen/es_conexiones.pdf", replace

* Tres paneles: rango horizontal común explícito, sin xcommon.
* EPD se representa en escala logarítmica para incluir valores extremos
* sin comprimir el grueso de la distribución; ECD y ES mantienen escala lineal.
foreach eje in conexiones volumen {
    local xvar "`log_conex'"
    local xtitulo "Conexiones (miles)"
    local ticks `"`ticks_conex'"'
    if "`eje'" == "volumen" {
        local xvar "`log_vol'"
        local xtitulo "Volumen producido (mill. m{sup:3})"
        local ticks `"`ticks_vol'"'
    }
    quietly summarize `xvar', meanonly
    local xmin = r(min)
    local xmax = r(max)
    assert r(N)>0
    foreach indicador in EPD ECD ES {
        local titulo "(a) Densidad de producción"
        local yvar "`indicador'"
        local referencia = 1
        local yticks "ylabel(, format(%5.2f) angle(horizontal) labsize(medium))"
        if "`indicador'" == "EPD" {
            local yvar "`log_epd'"
            local referencia = 0
            local yticks `"ylabel(`ticks_epd', angle(horizontal) labsize(medium))"'
        }
        if "`indicador'" == "ECD" local titulo "(b) Densidad de clientes"
        if "`indicador'" == "ES" local titulo "(c) Economías de escala"
        quietly count if !missing(`xvar',`yvar')
        assert r(N)>0
        twoway (scatter `yvar' `xvar' if !missing(`xvar',`yvar'), ///
            msymbol(O) msize(small) mcolor(navy%45)), ///
            xscale(range(`xmin' `xmax')) xlabel(`ticks', labsize(medium)) ///
            yscale(range(`referencia')) `yticks' ///
            yline(`referencia', lcolor(maroon) lpattern(dash)) ///
            xtitle("`xtitulo'", size(medium)) ytitle("`indicador'", size(medium)) ///
            title("`titulo'", size(medium)) legend(off) ///
            graphregion(color(white)) plotregion(color(white)) scheme(s2color) ///
            name(ee_`indicador'_`eje', replace)
    }
    graph combine ee_EPD_`eje' ee_ECD_`eje' ee_ES_`eje', cols(3) ///
        xsize(10) ysize(4) iscale(*1.15) graphregion(color(white)) imargin(1 1 1 1) ///
        scheme(s2color) name(ee_panel_`eje', replace)
    graph export "`repo'/Imagen/economias_`eje'.png", width(3000) replace
    graph export "`repo'/Imagen/economias_`eje'.pdf", replace
}
drop `log_conex' `log_vol' `log_epd'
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
