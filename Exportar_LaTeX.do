*===================================================================
* EXPORTACIÓN DE TABLAS DEL PAPER: MODELO DE CUATRO INSUMOS
* Ejecutar después de EE_desagregado.do, en la misma sesión de Stata.
* Uso: do "ruta/Exportar_LaTeX.do" "ruta/raiz/del/repositorio"
* Sin argumentos, usa la global repo definida por EE_desagregado.do.
* Solo presenta resultados almacenados por EE_desagregado.do.
* No estima, no repite nlcom, test ni estadísticas descriptivas.
*===================================================================

args repo
if "`repo'" == "" local repo "$repo"
if "`repo'" == "" {
    display as error "Ejecute primero EE_desagregado.do o indique la ruta del repositorio como argumento."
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
* Validar los resultados almacenados, informando qué matriz falla.
foreach mat in EE_DESC EE_SCALE EE_TECH EE_ETA_b EE_ETA_V EE_MOR_b EE_MOR_V {
    capture confirm matrix `mat'
    if _rc {
        display as error "Falta la matriz `mat'; ejecute el do-file de estimación actualizado."
        exit 498
    }
    display as text "`mat': " rowsof(`mat') " x " colsof(`mat')
}
foreach mat in EE_DESC EE_SCALE EE_TECH {
    if "`mat'" == "EE_DESC" {
        local nr = 21
        local nc = 6
    }
    else if "`mat'" == "EE_SCALE" {
        local nr = 3
        local nc = 6
    }
    else {
        local nr = 4
        local nc = 3
    }
    if rowsof(`mat') != `nr' | colsof(`mat') != `nc' {
        display as error "Dimensiones incorrectas en `mat': se esperaba `nr' x `nc'."
        exit 498
    }
}

* Presentar elasticidades desde r(b) y r(V) guardadas por nlcom.
* No depender de las dimensiones de r(table), ni volver a ejecutar nlcom.
* Se conserva la inferencia normal bilateral de la exportación original.
foreach mat in EE_ETA EE_MOR {
    if "`mat'" == "EE_ETA" {
        local n = 16
    }
    else {
        local n = 12
    }
    if rowsof(`mat'_b) != 1 | colsof(`mat'_b) != `n' | ///
        rowsof(`mat'_V) != `n' | colsof(`mat'_V) != `n' {
        display as error "Dimensiones incorrectas en `mat'_b o `mat'_V."
        exit 498
    }
    matrix `mat' = J(4, `n', .)
    forvalues j = 1/`n' {
        matrix `mat'[1,`j'] = el(`mat'_b,1,`j')
        matrix `mat'[2,`j'] = sqrt(el(`mat'_V,`j',`j'))
        if el(`mat',2,`j') > 0 & el(`mat',2,`j') < . {
            matrix `mat'[3,`j'] = el(`mat',1,`j') / el(`mat',2,`j')
            matrix `mat'[4,`j'] = 2*normal(-abs(el(`mat',3,`j')))
        }
    }
    matrix rownames `mat' = b se z p
}

* Los archivos se crean primero en temporales; se copian al final.
tempname fh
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
file write `fh' "Costo total (mill. S/) & " (strtrim(string(el(EE_DESC,1,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,1,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,1,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,1,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,1,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,1,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Volumen producido (mill. m" (char(36)) "^3" (char(36)) ") & " (strtrim(string(el(EE_DESC,2,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,2,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,2,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,2,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,2,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,2,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Precio del trabajo (S/ trab./mes) & " (strtrim(string(el(EE_DESC,3,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,3,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,3,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,3,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,3,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,3,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Precio del capital (tasa anual) & " (strtrim(string(el(EE_DESC,4,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,4,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,4,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,4,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,4,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,4,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Precio terceros (S/ m" (char(36)) "^3" (char(36)) ") & " (strtrim(string(el(EE_DESC,5,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,5,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,5,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,5,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,5,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,5,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Precio resto insumos (S/ m" (char(36)) "^3" (char(36)) ") & " (strtrim(string(el(EE_DESC,6,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,6,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,6,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,6,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,6,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,6,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Conexiones (miles) & " (strtrim(string(el(EE_DESC,7,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,7,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,7,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,7,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,7,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,7,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Área servida (km" (char(36)) "^2" (char(36)) ") & " (strtrim(string(el(EE_DESC,8,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,8,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,8,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,8,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,8,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,8,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Micromedición (" (char(92)) "%) & " (strtrim(string(el(EE_DESC,9,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,9,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,9,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,9,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,9,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,9,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Continuidad (h/día) & " (strtrim(string(el(EE_DESC,10,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,10,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,10,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,10,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,10,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,10,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Agua no facturada (" (char(92)) "%) & " (strtrim(string(el(EE_DESC,11,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,11,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,11,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,11,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,11,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,11,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Región Sierra (dummy) & " (strtrim(string(el(EE_DESC,12,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,12,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,12,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,12,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,12,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,12,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Región Selva (dummy) & " (strtrim(string(el(EE_DESC,13,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,13,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,13,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,13,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,13,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,13,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Tratamiento aguas (dummy) & " (strtrim(string(el(EE_DESC,14,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,14,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,14,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,14,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,14,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,14,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Tratamiento " (char(36)) ">60" (char(36)) (char(92)) "% (dummy) & " (strtrim(string(el(EE_DESC,15,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,15,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,15,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,15,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,15,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,15,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Fuente superficial (dummy) & " (strtrim(string(el(EE_DESC,16,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,16,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,16,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,16,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,16,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,16,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Fuente subterránea (dummy) & " (strtrim(string(el(EE_DESC,17,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,17,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,17,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,17,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,17,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,17,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Cuota trabajo (proporción) & " (strtrim(string(el(EE_DESC,18,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,18,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,18,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,18,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,18,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,18,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Cuota capital (proporción) & " (strtrim(string(el(EE_DESC,19,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,19,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,19,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,19,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,19,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,19,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Cuota terceros (proporción) & " (strtrim(string(el(EE_DESC,20,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,20,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,20,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,20,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,20,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,20,6),"%10.2f"))) " " (char(92)) (char(92)) _n
file write `fh' "Cuota resto insumos (proporción) & " (strtrim(string(el(EE_DESC,21,1),"%10.0f"))) " & " (strtrim(string(el(EE_DESC,21,2),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,21,3),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,21,4),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,21,5),"%10.2f"))) " & " (strtrim(string(el(EE_DESC,21,6),"%10.2f"))) " " (char(92)) (char(92)) _n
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

* 3-4. Exportar las matrices de elasticidades calculadas en la estimación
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
file write `fh' "Trabajo" " & " (strtrim(string(el(EE_ETA,1,1),"%10.3f"))) (cond(missing(el(EE_ETA,4,1)),"",cond(el(EE_ETA,4,1)<.01,"***",cond(el(EE_ETA,4,1)<.05,"**",cond(el(EE_ETA,4,1)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,2),"%10.3f"))) (cond(missing(el(EE_ETA,4,2)),"",cond(el(EE_ETA,4,2)<.01,"***",cond(el(EE_ETA,4,2)<.05,"**",cond(el(EE_ETA,4,2)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,3),"%10.3f"))) (cond(missing(el(EE_ETA,4,3)),"",cond(el(EE_ETA,4,3)<.01,"***",cond(el(EE_ETA,4,3)<.05,"**",cond(el(EE_ETA,4,3)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,4),"%10.3f"))) (cond(missing(el(EE_ETA,4,4)),"",cond(el(EE_ETA,4,4)<.01,"***",cond(el(EE_ETA,4,4)<.05,"**",cond(el(EE_ETA,4,4)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_ETA,2,1),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,2),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,3),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,4),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Capital" " & " (strtrim(string(el(EE_ETA,1,5),"%10.3f"))) (cond(missing(el(EE_ETA,4,5)),"",cond(el(EE_ETA,4,5)<.01,"***",cond(el(EE_ETA,4,5)<.05,"**",cond(el(EE_ETA,4,5)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,6),"%10.3f"))) (cond(missing(el(EE_ETA,4,6)),"",cond(el(EE_ETA,4,6)<.01,"***",cond(el(EE_ETA,4,6)<.05,"**",cond(el(EE_ETA,4,6)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,7),"%10.3f"))) (cond(missing(el(EE_ETA,4,7)),"",cond(el(EE_ETA,4,7)<.01,"***",cond(el(EE_ETA,4,7)<.05,"**",cond(el(EE_ETA,4,7)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,8),"%10.3f"))) (cond(missing(el(EE_ETA,4,8)),"",cond(el(EE_ETA,4,8)<.01,"***",cond(el(EE_ETA,4,8)<.05,"**",cond(el(EE_ETA,4,8)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_ETA,2,5),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,6),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,7),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,8),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Terceros" " & " (strtrim(string(el(EE_ETA,1,9),"%10.3f"))) (cond(missing(el(EE_ETA,4,9)),"",cond(el(EE_ETA,4,9)<.01,"***",cond(el(EE_ETA,4,9)<.05,"**",cond(el(EE_ETA,4,9)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,10),"%10.3f"))) (cond(missing(el(EE_ETA,4,10)),"",cond(el(EE_ETA,4,10)<.01,"***",cond(el(EE_ETA,4,10)<.05,"**",cond(el(EE_ETA,4,10)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,11),"%10.3f"))) (cond(missing(el(EE_ETA,4,11)),"",cond(el(EE_ETA,4,11)<.01,"***",cond(el(EE_ETA,4,11)<.05,"**",cond(el(EE_ETA,4,11)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,12),"%10.3f"))) (cond(missing(el(EE_ETA,4,12)),"",cond(el(EE_ETA,4,12)<.01,"***",cond(el(EE_ETA,4,12)<.05,"**",cond(el(EE_ETA,4,12)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_ETA,2,9),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,10),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,11),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,12),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Resto" " & " (strtrim(string(el(EE_ETA,1,13),"%10.3f"))) (cond(missing(el(EE_ETA,4,13)),"",cond(el(EE_ETA,4,13)<.01,"***",cond(el(EE_ETA,4,13)<.05,"**",cond(el(EE_ETA,4,13)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,14),"%10.3f"))) (cond(missing(el(EE_ETA,4,14)),"",cond(el(EE_ETA,4,14)<.01,"***",cond(el(EE_ETA,4,14)<.05,"**",cond(el(EE_ETA,4,14)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,15),"%10.3f"))) (cond(missing(el(EE_ETA,4,15)),"",cond(el(EE_ETA,4,15)<.01,"***",cond(el(EE_ETA,4,15)<.05,"**",cond(el(EE_ETA,4,15)<.10,"*",""))))) " & " (strtrim(string(el(EE_ETA,1,16),"%10.3f"))) (cond(missing(el(EE_ETA,4,16)),"",cond(el(EE_ETA,4,16)<.01,"***",cond(el(EE_ETA,4,16)<.05,"**",cond(el(EE_ETA,4,16)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_ETA,2,13),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,14),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,15),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_ETA,2,16),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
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
file write `fh' "Trabajo" " & " "--" " & " (strtrim(string(el(EE_MOR,1,1),"%10.3f"))) (cond(missing(el(EE_MOR,4,1)),"",cond(el(EE_MOR,4,1)<.01,"***",cond(el(EE_MOR,4,1)<.05,"**",cond(el(EE_MOR,4,1)<.10,"*",""))))) " & " (strtrim(string(el(EE_MOR,1,2),"%10.3f"))) (cond(missing(el(EE_MOR,4,2)),"",cond(el(EE_MOR,4,2)<.01,"***",cond(el(EE_MOR,4,2)<.05,"**",cond(el(EE_MOR,4,2)<.10,"*",""))))) " & " (strtrim(string(el(EE_MOR,1,3),"%10.3f"))) (cond(missing(el(EE_MOR,4,3)),"",cond(el(EE_MOR,4,3)<.01,"***",cond(el(EE_MOR,4,3)<.05,"**",cond(el(EE_MOR,4,3)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "" " & " "(" (strtrim(string(el(EE_MOR,2,1),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_MOR,2,2),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_MOR,2,3),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Capital" " & " (strtrim(string(el(EE_MOR,1,4),"%10.3f"))) (cond(missing(el(EE_MOR,4,4)),"",cond(el(EE_MOR,4,4)<.01,"***",cond(el(EE_MOR,4,4)<.05,"**",cond(el(EE_MOR,4,4)<.10,"*",""))))) " & " "--" " & " (strtrim(string(el(EE_MOR,1,5),"%10.3f"))) (cond(missing(el(EE_MOR,4,5)),"",cond(el(EE_MOR,4,5)<.01,"***",cond(el(EE_MOR,4,5)<.05,"**",cond(el(EE_MOR,4,5)<.10,"*",""))))) " & " (strtrim(string(el(EE_MOR,1,6),"%10.3f"))) (cond(missing(el(EE_MOR,4,6)),"",cond(el(EE_MOR,4,6)<.01,"***",cond(el(EE_MOR,4,6)<.05,"**",cond(el(EE_MOR,4,6)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_MOR,2,4),"%10.3f"))) ")" " & " "" " & " "(" (strtrim(string(el(EE_MOR,2,5),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_MOR,2,6),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Terceros" " & " (strtrim(string(el(EE_MOR,1,7),"%10.3f"))) (cond(missing(el(EE_MOR,4,7)),"",cond(el(EE_MOR,4,7)<.01,"***",cond(el(EE_MOR,4,7)<.05,"**",cond(el(EE_MOR,4,7)<.10,"*",""))))) " & " (strtrim(string(el(EE_MOR,1,8),"%10.3f"))) (cond(missing(el(EE_MOR,4,8)),"",cond(el(EE_MOR,4,8)<.01,"***",cond(el(EE_MOR,4,8)<.05,"**",cond(el(EE_MOR,4,8)<.10,"*",""))))) " & " "--" " & " (strtrim(string(el(EE_MOR,1,9),"%10.3f"))) (cond(missing(el(EE_MOR,4,9)),"",cond(el(EE_MOR,4,9)<.01,"***",cond(el(EE_MOR,4,9)<.05,"**",cond(el(EE_MOR,4,9)<.10,"*",""))))) " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_MOR,2,7),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_MOR,2,8),"%10.3f"))) ")" " & " "" " & " "(" (strtrim(string(el(EE_MOR,2,9),"%10.3f"))) ")" " " (char(92)) (char(92)) _n
file write `fh' "Resto" " & " (strtrim(string(el(EE_MOR,1,10),"%10.3f"))) (cond(missing(el(EE_MOR,4,10)),"",cond(el(EE_MOR,4,10)<.01,"***",cond(el(EE_MOR,4,10)<.05,"**",cond(el(EE_MOR,4,10)<.10,"*",""))))) " & " (strtrim(string(el(EE_MOR,1,11),"%10.3f"))) (cond(missing(el(EE_MOR,4,11)),"",cond(el(EE_MOR,4,11)<.01,"***",cond(el(EE_MOR,4,11)<.05,"**",cond(el(EE_MOR,4,11)<.10,"*",""))))) " & " (strtrim(string(el(EE_MOR,1,12),"%10.3f"))) (cond(missing(el(EE_MOR,4,12)),"",cond(el(EE_MOR,4,12)<.01,"***",cond(el(EE_MOR,4,12)<.05,"**",cond(el(EE_MOR,4,12)<.10,"*",""))))) " & " "--" " " (char(92)) (char(92)) _n
file write `fh' " " " & " "(" (strtrim(string(el(EE_MOR,2,10),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_MOR,2,11),"%10.3f"))) ")" " & " "(" (strtrim(string(el(EE_MOR,2,12),"%10.3f"))) ")" " & " "" " " (char(92)) (char(92)) _n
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
local n_EPD = el(EE_SCALE,1,1)
file write `fh' "Densidad de producción (" (char(36)) "E_{PD}" (char(36)) ")" " & " (strtrim(string(el(EE_SCALE,1,2),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,1,3),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,1,4),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,1,5),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,1,6),"%10.2f"))) " " (char(92)) (char(92)) _n
local n_ECD = el(EE_SCALE,2,1)
file write `fh' "Densidad de clientes (" (char(36)) "E_{CD}" (char(36)) ")" " & " (strtrim(string(el(EE_SCALE,2,2),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,2,3),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,2,4),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,2,5),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,2,6),"%10.2f"))) " " (char(92)) (char(92)) _n
local n_ES = el(EE_SCALE,3,1)
file write `fh' "Economías de escala (" (char(36)) "E_S" (char(36)) ")" " & " (strtrim(string(el(EE_SCALE,3,2),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,3,3),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,3,4),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,3,5),"%10.2f"))) " & " (strtrim(string(el(EE_SCALE,3,6),"%10.2f"))) " " (char(92)) (char(92)) _n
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
local p = el(EE_TECH,1,3)
local stat = el(EE_TECH,1,1)
local kind "F"
if missing(`stat') {
    local stat = el(EE_TECH,1,2)
    local kind "chi2"
}
file write `fh' "Ausencia de cambio tecnológico sesgado hacia insumos & " (char(36)) (char(92)) "varphi_{p1t}=" (char(92)) "varphi_{p2t}=" (char(92)) "varphi_{p3t}=0" (char(36)) " & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
local p = el(EE_TECH,2,3)
local stat = el(EE_TECH,2,1)
local kind "F"
if missing(`stat') {
    local stat = el(EE_TECH,2,2)
    local kind "chi2"
}
file write `fh' "Ausencia de interacción tecnológica con la estructura del sistema & " (char(36)) (char(92)) "lambda_{yt}=" (char(92)) "psi_{z1t}=" (char(92)) "psi_{z2t}=0" (char(36)) " & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
local p = el(EE_TECH,3,3)
local stat = el(EE_TECH,3,1)
local kind "F"
if missing(`stat') {
    local stat = el(EE_TECH,3,2)
    local kind "chi2"
}
file write `fh' "Ausencia del componente neutral & " (char(36)) (char(92)) "delta_t=" (char(92)) "delta_{tt}=0" (char(36)) " & " (cond("`kind'"=="F","F ",char(36)+char(92)+"chi^2"+char(36)+" ")) (strtrim(string(`stat',"%10.2f"))) " & " (cond(`p'<.001,char(36)+char(60)+"0.001"+char(36),strtrim(string(`p',"%7.3f")))) " " (char(92)) (char(92)) _n
local p = el(EE_TECH,4,3)
local stat = el(EE_TECH,4,1)
local kind "F"
if missing(`stat') {
    local stat = el(EE_TECH,4,2)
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
