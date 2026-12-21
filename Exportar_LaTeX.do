*===================================================================
* EXPORTACIÓN DE TABLAS DEL PAPER: MODELO DE CUATRO INSUMOS
* Ejecutar después de EE_desagregado.do, en la misma sesión de Stata.
* Uso: do "ruta/Exportar_LaTeX.do" "ruta/raiz/del/repositorio"
* No modifica la base de datos ni reestima el modelo.
*===================================================================

args repo
if "`repo'" == "" {
    display as error "Indique la ruta del repositorio como argumento del do-file."
    exit 198
}

* Verificar carpeta de destino y modelo antes de generar archivos.
foreach f in Resumen_datos Estimacion elas_precio morishima economias cambio_tec {
    capture confirm file "`repo'/Tablas/`f'.tex"
    if _rc {
        display as error "No se encontró Tablas/`f'.tex en la ruta indicada."
        exit 601
    }
}
capture estimates restore modelo_sur
if _rc {
    display as error "Ejecute primero EE_desagregado.do en esta sesión."
    exit 301
}
if "`e(cmd)'" != "sureg" {
    display as error "El resultado almacenado no corresponde al modelo SUR."
    exit 301
}
tempname guard
capture scalar `guard' = _b[S3:_cons]
if _rc {
    display as error "El resultado almacenado no es el modelo de cuatro insumos."
    exit 498
}
scalar drop `guard'
assert e(sample) == 1
foreach var in cto y1 w1 w2 w3 w4 z1 z2 z3 z4 z5 region_sierra region_selva dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub S1 S2 S3 S4 EPD ECD ES {
    confirm numeric variable `var'
}

* Los archivos se crean primero en temporales; se copian al final.
tempname fh Be Ve Bm Vm
tempfile td te tp tm ts tt
local nobs = e(N)
local df = e(df_r)
local bp = e(chi2_bp)
local dbp = e(df_bp)
local pbp = chi2tail(`dbp', `bp')

* 1. Estadísticas descriptivas
file open `fh' using "`td'", write text replace
file write `fh' (char(92)) "begin{table*}[t]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Estadísticas descriptivas}" _n
file write `fh' (char(92)) "label{tab:estadisticas}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lcccccc}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "textbf{Variables (datos anuales)} & " (char(92)) "textbf{N} & " (char(92)) "textbf{Mediana} & " (char(92)) "textbf{Media} & " (char(92)) "textbf{DE} & " (char(92)) "textbf{Mínimo} & " (char(92)) "textbf{Máximo} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
quietly summarize cto if e(sample), detail
file write `fh' "Costo total (mill. S/) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize y1 if e(sample), detail
file write `fh' "Volumen producido (mill. m" (char(36)) "^3" (char(36)) ") & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize w1 if e(sample), detail
file write `fh' "Precio del trabajo (S/ trab./mes) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize w2 if e(sample), detail
file write `fh' "Precio del capital (tasa anual) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize w3 if e(sample), detail
file write `fh' "Precio terceros (S/ m" (char(36)) "^3" (char(36)) ") & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize w4 if e(sample), detail
file write `fh' "Precio resto insumos (S/ m" (char(36)) "^3" (char(36)) ") & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize z1 if e(sample), detail
file write `fh' "Conexiones (miles) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize z2 if e(sample), detail
file write `fh' "Área servida (km" (char(36)) "^2" (char(36)) ") & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize z3 if e(sample), detail
file write `fh' "Micromedición (" (char(92)) "%) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize z4 if e(sample), detail
file write `fh' "Continuidad (h/día) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize z5 if e(sample), detail
file write `fh' "Agua no facturada (" (char(92)) "%) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize region_sierra if e(sample), detail
file write `fh' "Región Sierra (dummy) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize region_selva if e(sample), detail
file write `fh' "Región Selva (dummy) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize dummy_tar_gt_0 if e(sample), detail
file write `fh' "Tratamiento aguas (dummy) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize dummy_tar_gt_60 if e(sample), detail
file write `fh' "Tratamiento " (char(36)) ">60" (char(36)) (char(92)) "% (dummy) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize d_sup if e(sample), detail
file write `fh' "Fuente superficial (dummy) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize d_sub if e(sample), detail
file write `fh' "Fuente subterránea (dummy) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize S1 if e(sample), detail
file write `fh' "Cuota trabajo (proporción) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize S2 if e(sample), detail
file write `fh' "Cuota capital (proporción) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize S3 if e(sample), detail
file write `fh' "Cuota terceros (proporción) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize S4 if e(sample), detail
file write `fh' "Cuota resto insumos (proporción) & " (strtrim(string(r(N),"%10.0f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(mean),"%10.2f"))) " & " (strtrim(string(r(sd),"%10.2f"))) " & " (strtrim(string(r(min),"%10.2f"))) " & " (strtrim(string(r(max),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "vspace{0.2cm}" _n
file write `fh' (char(92)) "raggedright" _n
file write `fh' (char(92)) "footnotesize" _n
file write `fh' (char(92)) "textit{Fuente:} Base de datos de empresas prestadoras. DE: desviación estándar." _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'

* 2. Coeficientes de la función translog normalizada
file open `fh' using "`te'", write text replace
file write `fh' (char(92)) "begin{table}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "setlength{" (char(92)) "tabcolsep}{4pt}" _n
file write `fh' (char(92)) "caption{Resultados de la estimación de la función de costo translog normalizada}" _n
file write `fh' (char(92)) "label{tab:translog_estimacion}" _n
file write `fh' (char(92)) "begin{tabular}{llll}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "textbf{Parámetro} & " (char(92)) "textbf{Coeficiente} & " (char(92)) "textbf{Parámetro} & " (char(92)) "textbf{Coeficiente} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(36)) (char(92)) "beta_y" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm]/_se[ln_C_norm:ln_y1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm]/_se[ln_C_norm:ln_y1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm]/_se[ln_C_norm:ln_y1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm]/_se[ln_C_norm:ln_y1_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p2z2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_ln_z2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z2_norm]/_se[ln_C_norm:ln_p2_norm_ln_z2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z2_norm]/_se[ln_C_norm:ln_p2_norm_ln_z2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z2_norm]/_se[ln_C_norm:ln_p2_norm_ln_z2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z2_norm]/_se[ln_C_norm:ln_p2_norm_ln_z2_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm]/_se[ln_C_norm:ln_p1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm]/_se[ln_C_norm:ln_p1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm]/_se[ln_C_norm:ln_p1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm]/_se[ln_C_norm:ln_p1_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p2z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z3_norm]/_se[ln_C_norm:ln_p2_norm_ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z3_norm]/_se[ln_C_norm:ln_p2_norm_ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z3_norm]/_se[ln_C_norm:ln_p2_norm_ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z3_norm]/_se[ln_C_norm:ln_p2_norm_ln_z3_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm]/_se[ln_C_norm:ln_p2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm]/_se[ln_C_norm:ln_p2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm]/_se[ln_C_norm:ln_p2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm]/_se[ln_C_norm:ln_p2_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p2z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z4_norm]/_se[ln_C_norm:ln_p2_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z4_norm]/_se[ln_C_norm:ln_p2_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z4_norm]/_se[ln_C_norm:ln_p2_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z4_norm]/_se[ln_C_norm:ln_p2_norm_ln_z4_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm]/_se[ln_C_norm:ln_p3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm]/_se[ln_C_norm:ln_p3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm]/_se[ln_C_norm:ln_p3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm]/_se[ln_C_norm:ln_p3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p2z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z5_norm]/_se[ln_C_norm:ln_p2_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z5_norm]/_se[ln_C_norm:ln_p2_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z5_norm]/_se[ln_C_norm:ln_p2_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z5_norm]/_se[ln_C_norm:ln_p2_norm_ln_z5_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm]/_se[ln_C_norm:ln_z1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm]/_se[ln_C_norm:ln_z1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm]/_se[ln_C_norm:ln_z1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm]/_se[ln_C_norm:ln_z1_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p3z1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_ln_z1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z1_norm]/_se[ln_C_norm:ln_p3_norm_ln_z1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z1_norm]/_se[ln_C_norm:ln_p3_norm_ln_z1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z1_norm]/_se[ln_C_norm:ln_p3_norm_ln_z1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z1_norm]/_se[ln_C_norm:ln_p3_norm_ln_z1_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm]/_se[ln_C_norm:ln_z2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm]/_se[ln_C_norm:ln_z2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm]/_se[ln_C_norm:ln_z2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm]/_se[ln_C_norm:ln_z2_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p3z2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_ln_z2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z2_norm]/_se[ln_C_norm:ln_p3_norm_ln_z2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z2_norm]/_se[ln_C_norm:ln_p3_norm_ln_z2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z2_norm]/_se[ln_C_norm:ln_p3_norm_ln_z2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z2_norm]/_se[ln_C_norm:ln_p3_norm_ln_z2_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm]/_se[ln_C_norm:ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm]/_se[ln_C_norm:ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm]/_se[ln_C_norm:ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm]/_se[ln_C_norm:ln_z3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p3z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z3_norm]/_se[ln_C_norm:ln_p3_norm_ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z3_norm]/_se[ln_C_norm:ln_p3_norm_ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z3_norm]/_se[ln_C_norm:ln_p3_norm_ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z3_norm]/_se[ln_C_norm:ln_p3_norm_ln_z3_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm]/_se[ln_C_norm:ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm]/_se[ln_C_norm:ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm]/_se[ln_C_norm:ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm]/_se[ln_C_norm:ln_z4_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p3z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z4_norm]/_se[ln_C_norm:ln_p3_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z4_norm]/_se[ln_C_norm:ln_p3_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z4_norm]/_se[ln_C_norm:ln_p3_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z4_norm]/_se[ln_C_norm:ln_p3_norm_ln_z4_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm]/_se[ln_C_norm:ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm]/_se[ln_C_norm:ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm]/_se[ln_C_norm:ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm]/_se[ln_C_norm:ln_z5_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "eta_{p3z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z5_norm]/_se[ln_C_norm:ln_p3_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z5_norm]/_se[ln_C_norm:ln_p3_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z5_norm]/_se[ln_C_norm:ln_p3_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_ln_z5_norm]/_se[ln_C_norm:ln_p3_norm_ln_z5_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "beta_{yy}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_2]/_se[ln_C_norm:ln_y1_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_2]/_se[ln_C_norm:ln_y1_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_2]/_se[ln_C_norm:ln_y1_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_2]/_se[ln_C_norm:ln_y1_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z1z2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm_ln_z2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z2_norm]/_se[ln_C_norm:ln_z1_norm_ln_z2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z2_norm]/_se[ln_C_norm:ln_z1_norm_ln_z2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z2_norm]/_se[ln_C_norm:ln_z1_norm_ln_z2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z2_norm]/_se[ln_C_norm:ln_z1_norm_ln_z2_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p1p1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_2]/_se[ln_C_norm:ln_p1_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_2]/_se[ln_C_norm:ln_p1_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_2]/_se[ln_C_norm:ln_p1_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_2]/_se[ln_C_norm:ln_p1_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z1z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm_ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z3_norm]/_se[ln_C_norm:ln_z1_norm_ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z3_norm]/_se[ln_C_norm:ln_z1_norm_ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z3_norm]/_se[ln_C_norm:ln_z1_norm_ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z3_norm]/_se[ln_C_norm:ln_z1_norm_ln_z3_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p2p2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_2]/_se[ln_C_norm:ln_p2_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_2]/_se[ln_C_norm:ln_p2_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_2]/_se[ln_C_norm:ln_p2_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_2]/_se[ln_C_norm:ln_p2_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z1z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z4_norm]/_se[ln_C_norm:ln_z1_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z4_norm]/_se[ln_C_norm:ln_z1_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z4_norm]/_se[ln_C_norm:ln_z1_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z4_norm]/_se[ln_C_norm:ln_z1_norm_ln_z4_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p3p3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_2]/_se[ln_C_norm:ln_p3_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_2]/_se[ln_C_norm:ln_p3_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_2]/_se[ln_C_norm:ln_p3_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_2]/_se[ln_C_norm:ln_p3_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z1z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z5_norm]/_se[ln_C_norm:ln_z1_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z5_norm]/_se[ln_C_norm:ln_z1_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z5_norm]/_se[ln_C_norm:ln_z1_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_ln_z5_norm]/_se[ln_C_norm:ln_z1_norm_ln_z5_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z1z1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_2]/_se[ln_C_norm:ln_z1_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_2]/_se[ln_C_norm:ln_z1_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_2]/_se[ln_C_norm:ln_z1_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_2]/_se[ln_C_norm:ln_z1_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z2z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z2_norm_ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z3_norm]/_se[ln_C_norm:ln_z2_norm_ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z3_norm]/_se[ln_C_norm:ln_z2_norm_ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z3_norm]/_se[ln_C_norm:ln_z2_norm_ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z3_norm]/_se[ln_C_norm:ln_z2_norm_ln_z3_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z2z2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z2_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_2]/_se[ln_C_norm:ln_z2_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_2]/_se[ln_C_norm:ln_z2_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_2]/_se[ln_C_norm:ln_z2_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_2]/_se[ln_C_norm:ln_z2_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z2z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z2_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z4_norm]/_se[ln_C_norm:ln_z2_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z4_norm]/_se[ln_C_norm:ln_z2_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z4_norm]/_se[ln_C_norm:ln_z2_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z4_norm]/_se[ln_C_norm:ln_z2_norm_ln_z4_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z3z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z3_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_2]/_se[ln_C_norm:ln_z3_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_2]/_se[ln_C_norm:ln_z3_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_2]/_se[ln_C_norm:ln_z3_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_2]/_se[ln_C_norm:ln_z3_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z2z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z2_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z5_norm]/_se[ln_C_norm:ln_z2_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z5_norm]/_se[ln_C_norm:ln_z2_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z5_norm]/_se[ln_C_norm:ln_z2_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_ln_z5_norm]/_se[ln_C_norm:ln_z2_norm_ln_z5_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z4z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z4_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_2]/_se[ln_C_norm:ln_z4_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_2]/_se[ln_C_norm:ln_z4_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_2]/_se[ln_C_norm:ln_z4_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_2]/_se[ln_C_norm:ln_z4_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z3z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z3_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z4_norm]/_se[ln_C_norm:ln_z3_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z4_norm]/_se[ln_C_norm:ln_z3_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z4_norm]/_se[ln_C_norm:ln_z3_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z4_norm]/_se[ln_C_norm:ln_z3_norm_ln_z4_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{z5z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z5_norm_2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm_2]/_se[ln_C_norm:ln_z5_norm_2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm_2]/_se[ln_C_norm:ln_z5_norm_2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm_2]/_se[ln_C_norm:ln_z5_norm_2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z5_norm_2]/_se[ln_C_norm:ln_z5_norm_2]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z3z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z3_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z5_norm]/_se[ln_C_norm:ln_z3_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z5_norm]/_se[ln_C_norm:ln_z3_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z5_norm]/_se[ln_C_norm:ln_z3_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z3_norm_ln_z5_norm]/_se[ln_C_norm:ln_z3_norm_ln_z5_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{yp1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_p1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p1_norm]/_se[ln_C_norm:ln_y1_norm_ln_p1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p1_norm]/_se[ln_C_norm:ln_y1_norm_ln_p1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p1_norm]/_se[ln_C_norm:ln_y1_norm_ln_p1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p1_norm]/_se[ln_C_norm:ln_y1_norm_ln_p1_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "phi_{z4z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z4_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_ln_z5_norm]/_se[ln_C_norm:ln_z4_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_ln_z5_norm]/_se[ln_C_norm:ln_z4_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_ln_z5_norm]/_se[ln_C_norm:ln_z4_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z4_norm_ln_z5_norm]/_se[ln_C_norm:ln_z4_norm_ln_z5_norm]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{yp2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_p2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p2_norm]/_se[ln_C_norm:ln_y1_norm_ln_p2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p2_norm]/_se[ln_C_norm:ln_y1_norm_ln_p2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p2_norm]/_se[ln_C_norm:ln_y1_norm_ln_p2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p2_norm]/_se[ln_C_norm:ln_y1_norm_ln_p2_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{PT}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:dummy_tar_gt_0],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_0]/_se[ln_C_norm:dummy_tar_gt_0]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_0]/_se[ln_C_norm:dummy_tar_gt_0]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_0]/_se[ln_C_norm:dummy_tar_gt_0]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_0]/_se[ln_C_norm:dummy_tar_gt_0]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{yp3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_p3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p3_norm]/_se[ln_C_norm:ln_y1_norm_ln_p3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p3_norm]/_se[ln_C_norm:ln_y1_norm_ln_p3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p3_norm]/_se[ln_C_norm:ln_y1_norm_ln_p3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_p3_norm]/_se[ln_C_norm:ln_y1_norm_ln_p3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{TR60}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:dummy_tar_gt_60],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_60]/_se[ln_C_norm:dummy_tar_gt_60]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_60]/_se[ln_C_norm:dummy_tar_gt_60]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_60]/_se[ln_C_norm:dummy_tar_gt_60]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:dummy_tar_gt_60]/_se[ln_C_norm:dummy_tar_gt_60]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p1p2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_p2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p2_norm]/_se[ln_C_norm:ln_p1_norm_ln_p2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p2_norm]/_se[ln_C_norm:ln_p1_norm_ln_p2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p2_norm]/_se[ln_C_norm:ln_p1_norm_ln_p2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p2_norm]/_se[ln_C_norm:ln_p1_norm_ln_p2_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{SUP}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:d_sup],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:d_sup]/_se[ln_C_norm:d_sup]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:d_sup]/_se[ln_C_norm:d_sup]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:d_sup]/_se[ln_C_norm:d_sup]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:d_sup]/_se[ln_C_norm:d_sup]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p1p3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_p3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p3_norm]/_se[ln_C_norm:ln_p1_norm_ln_p3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p3_norm]/_se[ln_C_norm:ln_p1_norm_ln_p3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p3_norm]/_se[ln_C_norm:ln_p1_norm_ln_p3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_p3_norm]/_se[ln_C_norm:ln_p1_norm_ln_p3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{SUB}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:d_sub],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:d_sub]/_se[ln_C_norm:d_sub]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:d_sub]/_se[ln_C_norm:d_sub]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:d_sub]/_se[ln_C_norm:d_sub]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:d_sub]/_se[ln_C_norm:d_sub]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "gamma_{p2p3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_ln_p3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_p3_norm]/_se[ln_C_norm:ln_p2_norm_ln_p3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_p3_norm]/_se[ln_C_norm:ln_p2_norm_ln_p3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_p3_norm]/_se[ln_C_norm:ln_p2_norm_ln_p3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_p3_norm]/_se[ln_C_norm:ln_p2_norm_ln_p3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{SIE}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:region_sierra],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:region_sierra]/_se[ln_C_norm:region_sierra]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:region_sierra]/_se[ln_C_norm:region_sierra]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:region_sierra]/_se[ln_C_norm:region_sierra]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:region_sierra]/_se[ln_C_norm:region_sierra]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{yz1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_z1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z1_norm]/_se[ln_C_norm:ln_y1_norm_ln_z1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z1_norm]/_se[ln_C_norm:ln_y1_norm_ln_z1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z1_norm]/_se[ln_C_norm:ln_y1_norm_ln_z1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z1_norm]/_se[ln_C_norm:ln_y1_norm_ln_z1_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{SEL}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:region_selva],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:region_selva]/_se[ln_C_norm:region_selva]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:region_selva]/_se[ln_C_norm:region_selva]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:region_selva]/_se[ln_C_norm:region_selva]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:region_selva]/_se[ln_C_norm:region_selva]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{yz2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_z2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z2_norm]/_se[ln_C_norm:ln_y1_norm_ln_z2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z2_norm]/_se[ln_C_norm:ln_y1_norm_ln_z2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z2_norm]/_se[ln_C_norm:ln_y1_norm_ln_z2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z2_norm]/_se[ln_C_norm:ln_y1_norm_ln_z2_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "delta_t" (char(36)) " & " (strtrim(string(_b[ln_C_norm:t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:t]/_se[ln_C_norm:t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:t]/_se[ln_C_norm:t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:t]/_se[ln_C_norm:t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:t]/_se[ln_C_norm:t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{yz3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z3_norm]/_se[ln_C_norm:ln_y1_norm_ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z3_norm]/_se[ln_C_norm:ln_y1_norm_ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z3_norm]/_se[ln_C_norm:ln_y1_norm_ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z3_norm]/_se[ln_C_norm:ln_y1_norm_ln_z3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "delta_{tt}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:t2],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:t2]/_se[ln_C_norm:t2]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:t2]/_se[ln_C_norm:t2]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:t2]/_se[ln_C_norm:t2]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:t2]/_se[ln_C_norm:t2]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{yz4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z4_norm]/_se[ln_C_norm:ln_y1_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z4_norm]/_se[ln_C_norm:ln_y1_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z4_norm]/_se[ln_C_norm:ln_y1_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z4_norm]/_se[ln_C_norm:ln_y1_norm_ln_z4_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "lambda_{yt}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_t]/_se[ln_C_norm:ln_y1_norm_t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_t]/_se[ln_C_norm:ln_y1_norm_t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_t]/_se[ln_C_norm:ln_y1_norm_t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_t]/_se[ln_C_norm:ln_y1_norm_t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "phi_{yz5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_y1_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z5_norm]/_se[ln_C_norm:ln_y1_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z5_norm]/_se[ln_C_norm:ln_y1_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z5_norm]/_se[ln_C_norm:ln_y1_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_y1_norm_ln_z5_norm]/_se[ln_C_norm:ln_y1_norm_ln_z5_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "varphi_{p1t}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_t]/_se[ln_C_norm:ln_p1_norm_t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_t]/_se[ln_C_norm:ln_p1_norm_t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_t]/_se[ln_C_norm:ln_p1_norm_t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_t]/_se[ln_C_norm:ln_p1_norm_t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "eta_{p1z1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_z1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z1_norm]/_se[ln_C_norm:ln_p1_norm_ln_z1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z1_norm]/_se[ln_C_norm:ln_p1_norm_ln_z1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z1_norm]/_se[ln_C_norm:ln_p1_norm_ln_z1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z1_norm]/_se[ln_C_norm:ln_p1_norm_ln_z1_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "varphi_{p2t}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_t]/_se[ln_C_norm:ln_p2_norm_t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_t]/_se[ln_C_norm:ln_p2_norm_t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_t]/_se[ln_C_norm:ln_p2_norm_t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_t]/_se[ln_C_norm:ln_p2_norm_t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "eta_{p1z2}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_z2_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z2_norm]/_se[ln_C_norm:ln_p1_norm_ln_z2_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z2_norm]/_se[ln_C_norm:ln_p1_norm_ln_z2_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z2_norm]/_se[ln_C_norm:ln_p1_norm_ln_z2_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z2_norm]/_se[ln_C_norm:ln_p1_norm_ln_z2_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "varphi_{p3t}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p3_norm_t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_t]/_se[ln_C_norm:ln_p3_norm_t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_t]/_se[ln_C_norm:ln_p3_norm_t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_t]/_se[ln_C_norm:ln_p3_norm_t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p3_norm_t]/_se[ln_C_norm:ln_p3_norm_t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "eta_{p1z3}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_z3_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z3_norm]/_se[ln_C_norm:ln_p1_norm_ln_z3_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z3_norm]/_se[ln_C_norm:ln_p1_norm_ln_z3_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z3_norm]/_se[ln_C_norm:ln_p1_norm_ln_z3_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z3_norm]/_se[ln_C_norm:ln_p1_norm_ln_z3_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "psi_{z1t}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z1_norm_t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_t]/_se[ln_C_norm:ln_z1_norm_t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_t]/_se[ln_C_norm:ln_z1_norm_t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_t]/_se[ln_C_norm:ln_z1_norm_t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z1_norm_t]/_se[ln_C_norm:ln_z1_norm_t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "eta_{p1z4}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_z4_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z4_norm]/_se[ln_C_norm:ln_p1_norm_ln_z4_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z4_norm]/_se[ln_C_norm:ln_p1_norm_ln_z4_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z4_norm]/_se[ln_C_norm:ln_p1_norm_ln_z4_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z4_norm]/_se[ln_C_norm:ln_p1_norm_ln_z4_norm]))<.10,"*",""))))) " & " (char(36)) (char(92)) "psi_{z2t}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_z2_norm_t],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_t]/_se[ln_C_norm:ln_z2_norm_t]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_t]/_se[ln_C_norm:ln_z2_norm_t]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_t]/_se[ln_C_norm:ln_z2_norm_t]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_z2_norm_t]/_se[ln_C_norm:ln_z2_norm_t]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "eta_{p1z5}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p1_norm_ln_z5_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z5_norm]/_se[ln_C_norm:ln_p1_norm_ln_z5_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z5_norm]/_se[ln_C_norm:ln_p1_norm_ln_z5_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z5_norm]/_se[ln_C_norm:ln_p1_norm_ln_z5_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p1_norm_ln_z5_norm]/_se[ln_C_norm:ln_p1_norm_ln_z5_norm]))<.10,"*",""))))) " & " "Constante & " (strtrim(string(_b[ln_C_norm:_cons],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:_cons]/_se[ln_C_norm:_cons]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:_cons]/_se[ln_C_norm:_cons]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:_cons]/_se[ln_C_norm:_cons]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:_cons]/_se[ln_C_norm:_cons]))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' (char(36)) (char(92)) "eta_{p2z1}" (char(36)) " & " (strtrim(string(_b[ln_C_norm:ln_p2_norm_ln_z1_norm],"%10.4f"))) (cond(missing(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z1_norm]/_se[ln_C_norm:ln_p2_norm_ln_z1_norm]))),"",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z1_norm]/_se[ln_C_norm:ln_p2_norm_ln_z1_norm]))<.01,"***",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z1_norm]/_se[ln_C_norm:ln_p2_norm_ln_z1_norm]))<.05,"**",cond(2*ttail(`df',abs(_b[ln_C_norm:ln_p2_norm_ln_z1_norm]/_se[ln_C_norm:ln_p2_norm_ln_z1_norm]))<.10,"*",""))))) " & " "Observaciones & " (strtrim(string(`nobs',"%10.0f"))) " " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "multicolumn{4}{p{0.92" (char(92)) "linewidth}}{" (char(92)) "footnotesize Nota: *, ** y *** indican significancia estadística al 10" (char(92)) "%, 5" (char(92)) "% y 1" (char(92)) "%, respectivamente. Prueba de Breusch--Pagan: " (char(36)) (char(92)) "chi^2(" (strtrim(string(`dbp',"%8.0f"))) ") = " (strtrim(string(`bp',"%12.3f"))) (char(36)) ", " (char(36)) "p" (cond(`pbp'<.001,char(60),"=")) " " (cond(`pbp'<.001,"0.001",strtrim(string(`pbp',"%7.3f")))) (char(36)) ".} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "end{tabular}" _n
file write `fh' (char(92)) "end{table}" _n
file close `fh'

* 3-4. Recuperar las elasticidades y sus varianzas con método delta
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

matrix `Be' = r(b)
matrix `Ve' = r(V)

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

matrix `Bm' = r(b)
matrix `Vm' = r(V)

file open `fh' using "`tp'", write text replace
file write `fh' (char(92)) "begin{table*}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Elasticidades-precio de demanda condicionada de insumos}" _n
file write `fh' (char(92)) "label{tab:elasticidades_precio_insumos}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lcccc@{}}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "textbf{Insumos} & " (char(92)) "textbf{Trabajo} & " (char(92)) "textbf{Capital} & " (char(92)) "textbf{Terceros} & " (char(92)) "textbf{Resto} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Trabajo" " & " (strtrim(string(el(`Be',1,1),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,1)/sqrt(el(`Ve',1,1))))),"",cond(2*normal(-abs(el(`Be',1,1)/sqrt(el(`Ve',1,1))))<.01,"***",cond(2*normal(-abs(el(`Be',1,1)/sqrt(el(`Ve',1,1))))<.05,"**",cond(2*normal(-abs(el(`Be',1,1)/sqrt(el(`Ve',1,1))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,2),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,2)/sqrt(el(`Ve',2,2))))),"",cond(2*normal(-abs(el(`Be',1,2)/sqrt(el(`Ve',2,2))))<.01,"***",cond(2*normal(-abs(el(`Be',1,2)/sqrt(el(`Ve',2,2))))<.05,"**",cond(2*normal(-abs(el(`Be',1,2)/sqrt(el(`Ve',2,2))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,3),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,3)/sqrt(el(`Ve',3,3))))),"",cond(2*normal(-abs(el(`Be',1,3)/sqrt(el(`Ve',3,3))))<.01,"***",cond(2*normal(-abs(el(`Be',1,3)/sqrt(el(`Ve',3,3))))<.05,"**",cond(2*normal(-abs(el(`Be',1,3)/sqrt(el(`Ve',3,3))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,4),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,4)/sqrt(el(`Ve',4,4))))),"",cond(2*normal(-abs(el(`Be',1,4)/sqrt(el(`Ve',4,4))))<.01,"***",cond(2*normal(-abs(el(`Be',1,4)/sqrt(el(`Ve',4,4))))<.05,"**",cond(2*normal(-abs(el(`Be',1,4)/sqrt(el(`Ve',4,4))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Ve',1,1)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',2,2)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',3,3)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',4,4)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Capital" " & " (strtrim(string(el(`Be',1,5),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,5)/sqrt(el(`Ve',5,5))))),"",cond(2*normal(-abs(el(`Be',1,5)/sqrt(el(`Ve',5,5))))<.01,"***",cond(2*normal(-abs(el(`Be',1,5)/sqrt(el(`Ve',5,5))))<.05,"**",cond(2*normal(-abs(el(`Be',1,5)/sqrt(el(`Ve',5,5))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,6),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,6)/sqrt(el(`Ve',6,6))))),"",cond(2*normal(-abs(el(`Be',1,6)/sqrt(el(`Ve',6,6))))<.01,"***",cond(2*normal(-abs(el(`Be',1,6)/sqrt(el(`Ve',6,6))))<.05,"**",cond(2*normal(-abs(el(`Be',1,6)/sqrt(el(`Ve',6,6))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,7),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,7)/sqrt(el(`Ve',7,7))))),"",cond(2*normal(-abs(el(`Be',1,7)/sqrt(el(`Ve',7,7))))<.01,"***",cond(2*normal(-abs(el(`Be',1,7)/sqrt(el(`Ve',7,7))))<.05,"**",cond(2*normal(-abs(el(`Be',1,7)/sqrt(el(`Ve',7,7))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,8),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,8)/sqrt(el(`Ve',8,8))))),"",cond(2*normal(-abs(el(`Be',1,8)/sqrt(el(`Ve',8,8))))<.01,"***",cond(2*normal(-abs(el(`Be',1,8)/sqrt(el(`Ve',8,8))))<.05,"**",cond(2*normal(-abs(el(`Be',1,8)/sqrt(el(`Ve',8,8))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Ve',5,5)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',6,6)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',7,7)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',8,8)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Terceros" " & " (strtrim(string(el(`Be',1,9),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,9)/sqrt(el(`Ve',9,9))))),"",cond(2*normal(-abs(el(`Be',1,9)/sqrt(el(`Ve',9,9))))<.01,"***",cond(2*normal(-abs(el(`Be',1,9)/sqrt(el(`Ve',9,9))))<.05,"**",cond(2*normal(-abs(el(`Be',1,9)/sqrt(el(`Ve',9,9))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,10),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,10)/sqrt(el(`Ve',10,10))))),"",cond(2*normal(-abs(el(`Be',1,10)/sqrt(el(`Ve',10,10))))<.01,"***",cond(2*normal(-abs(el(`Be',1,10)/sqrt(el(`Ve',10,10))))<.05,"**",cond(2*normal(-abs(el(`Be',1,10)/sqrt(el(`Ve',10,10))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,11),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,11)/sqrt(el(`Ve',11,11))))),"",cond(2*normal(-abs(el(`Be',1,11)/sqrt(el(`Ve',11,11))))<.01,"***",cond(2*normal(-abs(el(`Be',1,11)/sqrt(el(`Ve',11,11))))<.05,"**",cond(2*normal(-abs(el(`Be',1,11)/sqrt(el(`Ve',11,11))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,12),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,12)/sqrt(el(`Ve',12,12))))),"",cond(2*normal(-abs(el(`Be',1,12)/sqrt(el(`Ve',12,12))))<.01,"***",cond(2*normal(-abs(el(`Be',1,12)/sqrt(el(`Ve',12,12))))<.05,"**",cond(2*normal(-abs(el(`Be',1,12)/sqrt(el(`Ve',12,12))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Ve',9,9)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',10,10)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',11,11)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',12,12)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Resto" " & " (strtrim(string(el(`Be',1,13),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,13)/sqrt(el(`Ve',13,13))))),"",cond(2*normal(-abs(el(`Be',1,13)/sqrt(el(`Ve',13,13))))<.01,"***",cond(2*normal(-abs(el(`Be',1,13)/sqrt(el(`Ve',13,13))))<.05,"**",cond(2*normal(-abs(el(`Be',1,13)/sqrt(el(`Ve',13,13))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,14),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,14)/sqrt(el(`Ve',14,14))))),"",cond(2*normal(-abs(el(`Be',1,14)/sqrt(el(`Ve',14,14))))<.01,"***",cond(2*normal(-abs(el(`Be',1,14)/sqrt(el(`Ve',14,14))))<.05,"**",cond(2*normal(-abs(el(`Be',1,14)/sqrt(el(`Ve',14,14))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,15),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,15)/sqrt(el(`Ve',15,15))))),"",cond(2*normal(-abs(el(`Be',1,15)/sqrt(el(`Ve',15,15))))<.01,"***",cond(2*normal(-abs(el(`Be',1,15)/sqrt(el(`Ve',15,15))))<.05,"**",cond(2*normal(-abs(el(`Be',1,15)/sqrt(el(`Ve',15,15))))<.10,"*",""))))) " & " (strtrim(string(el(`Be',1,16),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Be',1,16)/sqrt(el(`Ve',16,16))))),"",cond(2*normal(-abs(el(`Be',1,16)/sqrt(el(`Ve',16,16))))<.01,"***",cond(2*normal(-abs(el(`Be',1,16)/sqrt(el(`Ve',16,16))))<.05,"**",cond(2*normal(-abs(el(`Be',1,16)/sqrt(el(`Ve',16,16))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Ve',13,13)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',14,14)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',15,15)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Ve',16,16)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "vspace{1mm}" _n
file write `fh' (char(92)) "begin{minipage}{" (char(92)) "textwidth}" _n
file write `fh' (char(92)) "footnotesize" _n
file write `fh' (char(92)) "textit{Nota:} Errores estándar entre paréntesis (método delta). Evaluadas en el punto de expansión. Las elasticidades propias se ubican en la diagonal principal. *, ** y *** indican significancia estadística al 10" (char(92)) "%, 5" (char(92)) "% y 1" (char(92)) "%, respectivamente. " (char(92)) (char(92)) _n
file write `fh' (char(92)) "textit{Fuente:} Elaboración propia a partir de los resultados del modelo." _n
file write `fh' (char(92)) "end{minipage}" _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'

file open `fh' using "`tm'", write text replace
file write `fh' (char(92)) "begin{table*}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Elasticidades de sustitución de Morishima}" _n
file write `fh' (char(92)) "label{tab:morishima}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}lcccc@{}}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "textbf{Insumos} & " (char(92)) "textbf{Trabajo} & " (char(92)) "textbf{Capital} & " (char(92)) "textbf{Terceros} & " (char(92)) "textbf{Resto} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Trabajo" " & " "--" " & " (strtrim(string(el(`Bm',1,1),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,1)/sqrt(el(`Vm',1,1))))),"",cond(2*normal(-abs(el(`Bm',1,1)/sqrt(el(`Vm',1,1))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,1)/sqrt(el(`Vm',1,1))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,1)/sqrt(el(`Vm',1,1))))<.10,"*",""))))) " & " (strtrim(string(el(`Bm',1,2),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,2)/sqrt(el(`Vm',2,2))))),"",cond(2*normal(-abs(el(`Bm',1,2)/sqrt(el(`Vm',2,2))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,2)/sqrt(el(`Vm',2,2))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,2)/sqrt(el(`Vm',2,2))))<.10,"*",""))))) " & " (strtrim(string(el(`Bm',1,3),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,3)/sqrt(el(`Vm',3,3))))),"",cond(2*normal(-abs(el(`Bm',1,3)/sqrt(el(`Vm',3,3))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,3)/sqrt(el(`Vm',3,3))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,3)/sqrt(el(`Vm',3,3))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "" " & " "(" (strtrim(string(sqrt(el(`Vm',1,1)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Vm',2,2)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Vm',3,3)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Capital" " & " (strtrim(string(el(`Bm',1,4),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,4)/sqrt(el(`Vm',4,4))))),"",cond(2*normal(-abs(el(`Bm',1,4)/sqrt(el(`Vm',4,4))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,4)/sqrt(el(`Vm',4,4))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,4)/sqrt(el(`Vm',4,4))))<.10,"*",""))))) " & " "--" " & " (strtrim(string(el(`Bm',1,5),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,5)/sqrt(el(`Vm',5,5))))),"",cond(2*normal(-abs(el(`Bm',1,5)/sqrt(el(`Vm',5,5))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,5)/sqrt(el(`Vm',5,5))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,5)/sqrt(el(`Vm',5,5))))<.10,"*",""))))) " & " (strtrim(string(el(`Bm',1,6),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,6)/sqrt(el(`Vm',6,6))))),"",cond(2*normal(-abs(el(`Bm',1,6)/sqrt(el(`Vm',6,6))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,6)/sqrt(el(`Vm',6,6))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,6)/sqrt(el(`Vm',6,6))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Vm',4,4)),"%10.3f"))) ")" " & " "" " & " "(" (strtrim(string(sqrt(el(`Vm',5,5)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Vm',6,6)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Terceros" " & " (strtrim(string(el(`Bm',1,7),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,7)/sqrt(el(`Vm',7,7))))),"",cond(2*normal(-abs(el(`Bm',1,7)/sqrt(el(`Vm',7,7))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,7)/sqrt(el(`Vm',7,7))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,7)/sqrt(el(`Vm',7,7))))<.10,"*",""))))) " & " (strtrim(string(el(`Bm',1,8),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,8)/sqrt(el(`Vm',8,8))))),"",cond(2*normal(-abs(el(`Bm',1,8)/sqrt(el(`Vm',8,8))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,8)/sqrt(el(`Vm',8,8))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,8)/sqrt(el(`Vm',8,8))))<.10,"*",""))))) " & " "--" " & " (strtrim(string(el(`Bm',1,9),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,9)/sqrt(el(`Vm',9,9))))),"",cond(2*normal(-abs(el(`Bm',1,9)/sqrt(el(`Vm',9,9))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,9)/sqrt(el(`Vm',9,9))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,9)/sqrt(el(`Vm',9,9))))<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Vm',7,7)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Vm',8,8)),"%10.3f"))) ")" " & " "" " & " "(" (strtrim(string(sqrt(el(`Vm',9,9)),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Resto" " & " (strtrim(string(el(`Bm',1,10),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,10)/sqrt(el(`Vm',10,10))))),"",cond(2*normal(-abs(el(`Bm',1,10)/sqrt(el(`Vm',10,10))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,10)/sqrt(el(`Vm',10,10))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,10)/sqrt(el(`Vm',10,10))))<.10,"*",""))))) " & " (strtrim(string(el(`Bm',1,11),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,11)/sqrt(el(`Vm',11,11))))),"",cond(2*normal(-abs(el(`Bm',1,11)/sqrt(el(`Vm',11,11))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,11)/sqrt(el(`Vm',11,11))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,11)/sqrt(el(`Vm',11,11))))<.10,"*",""))))) " & " (strtrim(string(el(`Bm',1,12),"%10.3f"))) (cond(missing(2*normal(-abs(el(`Bm',1,12)/sqrt(el(`Vm',12,12))))),"",cond(2*normal(-abs(el(`Bm',1,12)/sqrt(el(`Vm',12,12))))<.01,"***",cond(2*normal(-abs(el(`Bm',1,12)/sqrt(el(`Vm',12,12))))<.05,"**",cond(2*normal(-abs(el(`Bm',1,12)/sqrt(el(`Vm',12,12))))<.10,"*",""))))) " & " "--" " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(sqrt(el(`Vm',10,10)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Vm',11,11)),"%10.3f"))) ")" " & " "(" (strtrim(string(sqrt(el(`Vm',12,12)),"%10.3f"))) ")" " & " "" " " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "vspace{1mm}" _n
file write `fh' (char(92)) "begin{minipage}{" (char(92)) "textwidth}" _n
file write `fh' (char(92)) "footnotesize" _n
file write `fh' (char(92)) "textit{Nota:} Errores estándar entre paréntesis (método delta). Evaluadas en el punto de expansión; " (char(36)) "M_{ij}=" (char(92)) "eta_{ij}-" (char(92)) "eta_{jj}" (char(36)) " es direccional. *, ** y *** indican significancia estadística al 10" (char(92)) "%, 5" (char(92)) "% y 1" (char(92)) "%, respectivamente. " (char(92)) (char(92)) _n
file write `fh' (char(92)) "textit{Fuente:} Elaboración propia a partir de los resultados del modelo." _n
file write `fh' (char(92)) "end{minipage}" _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'

* 5. Distribución de economías de densidad y escala
file open `fh' using "`ts'", write text replace
file write `fh' (char(92)) "begin{table}[htbp]" _n
file write `fh' (char(92)) "raggedright" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Distribución de las economías de densidad de producción, densidad de clientes y escala}" _n
file write `fh' (char(92)) "label{tab:escala}" _n
file write `fh' (char(92)) "begin{tabular}{lccccc}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' " & P10 & P25 & P50 & P75 & P90 " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
quietly summarize EPD if e(sample), detail
local n_EPD = r(N)
file write `fh' "Densidad de producción (" (char(36)) "E_{PD}" (char(36)) ")" " & " (strtrim(string(r(p10),"%10.2f"))) " & " (strtrim(string(r(p25),"%10.2f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(p75),"%10.2f"))) " & " (strtrim(string(r(p90),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize ECD if e(sample), detail
local n_ECD = r(N)
file write `fh' "Densidad de clientes (" (char(36)) "E_{CD}" (char(36)) ")" " & " (strtrim(string(r(p10),"%10.2f"))) " & " (strtrim(string(r(p25),"%10.2f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(p75),"%10.2f"))) " & " (strtrim(string(r(p90),"%10.2f"))) " " (char(92)) (char(92)) _n
quietly summarize ES if e(sample), detail
local n_ES = r(N)
file write `fh' "Economías de escala (" (char(36)) "E_S" (char(36)) ")" " & " (strtrim(string(r(p10),"%10.2f"))) " & " (strtrim(string(r(p25),"%10.2f"))) " & " (strtrim(string(r(p50),"%10.2f"))) " & " (strtrim(string(r(p75),"%10.2f"))) " & " (strtrim(string(r(p90),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "multicolumn{6}{l}{" (char(92)) "footnotesize Observaciones válidas: EPD = " (strtrim(string(`n_EPD',"%8.0f"))) ", ECD = " (strtrim(string(`n_ECD',"%8.0f"))) ", ES = " (strtrim(string(`n_ES',"%8.0f"))) ".} " (char(92)) (char(92)) _n
file write `fh' (char(92)) "multicolumn{6}{l}{" (char(92)) "footnotesize Fuente: Elaboración propia a partir de los resultados del modelo.}" _n
file write `fh' (char(92)) "end{tabular}" _n
file write `fh' (char(92)) "end{table}" _n
file close `fh'

* 6. Pruebas conjuntas de cambio tecnológico
file open `fh' using "`tt'", write text replace
file write `fh' (char(92)) "begin{table*}[htbp]" _n
file write `fh' (char(92)) "centering" _n
file write `fh' (char(92)) "small" _n
file write `fh' (char(92)) "caption{Pruebas de restricciones sobre el cambio tecnológico en la función de costos}" _n
file write `fh' (char(92)) "label{tab:cambio_tec}" _n
file write `fh' (char(92)) "begin{tabular*}{" (char(92)) "textwidth}{@{" (char(92)) "extracolsep{" (char(92)) "fill}}p{0.30" (char(92)) "textwidth}p{0.43" (char(92)) "textwidth}cc}" _n
file write `fh' (char(92)) "hline" _n
file write `fh' "Restricción (hipótesis nula) & Definición & Estadístico & Probabilidad " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
quietly test ([ln_C_norm]ln_p1_norm_t = 0) ///
    ([ln_C_norm]ln_p2_norm_t = 0) ///
    ([ln_C_norm]ln_p3_norm_t = 0)
local p = r(p)
local stat = r(F)
local kind "F"
if missing(`stat') {
    local stat = r(chi2)
    local kind "chi2"
}
file write `fh' "Ausencia de cambio tecnológico sesgado hacia insumos & " (char(36)) (char(92)) "varphi_{p1t}=" (char(92)) "varphi_{p2t}=" (char(92)) "varphi_{p3t}=0" (char(36)) " & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
quietly test ([ln_C_norm]ln_y1_norm_t = 0) ///
    ([ln_C_norm]ln_z1_norm_t = 0) ///
    ([ln_C_norm]ln_z2_norm_t = 0)
local p = r(p)
local stat = r(F)
local kind "F"
if missing(`stat') {
    local stat = r(chi2)
    local kind "chi2"
}
file write `fh' "Ausencia de interacción tecnológica con la estructura del sistema & " (char(36)) (char(92)) "lambda_{yt}=" (char(92)) "psi_{z1t}=" (char(92)) "psi_{z2t}=0" (char(36)) " & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
quietly test ([ln_C_norm]t = 0) ///
    ([ln_C_norm]t2 = 0)
local p = r(p)
local stat = r(F)
local kind "F"
if missing(`stat') {
    local stat = r(chi2)
    local kind "chi2"
}
file write `fh' "Ausencia del componente neutral & " (char(36)) (char(92)) "delta_t=" (char(92)) "delta_{tt}=0" (char(36)) " & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
quietly test ([ln_C_norm]t = 0) ///
    ([ln_C_norm]t2 = 0) ///
    ([ln_C_norm]ln_y1_norm_t = 0) ///
    ([ln_C_norm]ln_p1_norm_t = 0) ///
    ([ln_C_norm]ln_p2_norm_t = 0) ///
    ([ln_C_norm]ln_p3_norm_t = 0) ///
    ([ln_C_norm]ln_z1_norm_t = 0) ///
    ([ln_C_norm]ln_z2_norm_t = 0)
local p = r(p)
local stat = r(F)
local kind "F"
if missing(`stat') {
    local stat = r(chi2)
    local kind "chi2"
}
file write `fh' "Ausencia de cambio tecnológico total & Todas las restricciones anteriores & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
file write `fh' (char(92)) "hline" _n
file write `fh' (char(92)) "multicolumn{4}{l}{" (char(92)) "footnotesize Fuente: Elaboración propia a partir de los resultados del modelo.}" _n
file write `fh' (char(92)) "end{tabular*}" _n
file write `fh' (char(92)) "end{table*}" _n
file close `fh'

* Copiar a las rutas que ya utiliza el paper (solo si todo se generó).
copy "`td'" "`repo'/Tablas/Resumen_datos.tex", replace
copy "`te'" "`repo'/Tablas/Estimacion.tex", replace
copy "`tp'" "`repo'/Tablas/elas_precio.tex", replace
copy "`tm'" "`repo'/Tablas/morishima.tex", replace
copy "`ts'" "`repo'/Tablas/economias.tex", replace
copy "`tt'" "`repo'/Tablas/cambio_tec.tex", replace
estimates restore modelo_sur
display as result "Se actualizaron las seis tablas LaTeX en `repo'/Tablas."
