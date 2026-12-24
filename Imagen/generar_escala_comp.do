* Reproducir Figura 2 desde la raíz del repositorio.
* Ejecutar: do "Imagen/generar_escala_comp.do"
preserve
import delimited using "Datos_literatura/economias_verificadas.csv", ///
    delimiters(";") varnames(1) encoding("utf-8") clear
assert inlist(tipo_costo,1,2,3)
assert inlist(indicador,"EPD","EDC","ES")
gen byte metric = cond(indicador=="EPD",1,cond(indicador=="EDC",2,3))
assert (!missing(valor) & missing(lim_inf,lim_sup)) | ///
    (missing(valor) & !missing(lim_inf,lim_sup) & lim_inf<=lim_sup)
isid autor anio tipo_costo indicador
sort tipo_costo metric valor autor
by tipo_costo metric: gen int orden = sum(!missing(valor))
by tipo_costo metric: egen int n = count(valor)
gen double xpos = metric + cond(n>1,-.16+.32*(orden-1)/max(n-1,1),0) if !missing(valor)
gen double xr = metric+.22 if missing(valor)
by tipo_costo metric: egen double med = median(valor)
egen byte tag = tag(tipo_costo metric)
gen double xlo = metric-.28
gen double xhi = metric+.28
forvalues t = 1/3 {
    local titulo "Costos variables" "(corto plazo)"
    if `t'==2 local titulo "Costos variables" "de largo plazo"
    if `t'==3 local titulo "Costos totales" " "
    twoway (scatter valor xpos if tipo_costo==`t', mcolor("52 98 125") msymbol(O) msize(small)) ///
           (rcap lim_sup lim_inf xr if tipo_costo==`t', lcolor("52 98 125")) ///
           (pcspike med xlo med xhi if tipo_costo==`t' & tag, lcolor(black) lwidth(medthick)), ///
           title(`titulo', size(medsmall)) ///
           xlabel(1 "EPD" 2 "EDC" 3 "ES", labsize(medsmall)) ///
           ylabel(.5(.5)4, angle(horizontal) labsize(small) grid) ///
           xscale(range(.55 3.45)) yscale(range(.35 4.15)) ///
           yline(1, lcolor(gs7) lpattern(dash)) ///
           xtitle("") ytitle("") legend(off) ///
           graphregion(color(white)) plotregion(color(white)) ///
           name(lit`t', replace)
}
graph combine lit1 lit2 lit3, rows(1) ycommon xcommon ///
    l1title("Valor del indicador") graphregion(color(white)) xsize(10) ysize(3.6)
graph export "Imagen/escala_comp_revisada.pdf", replace
restore
