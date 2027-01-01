* Comparar modelo completo y modelo 3 (50 parámetros libres).
* Ejecutar después de EE_desagregado.do en la misma sesión de Stata.
* No sustituye modelo_sur, las tablas ni las figuras del paper.
args repo
set more off
if "`repo'" == "" local repo "$repo"
if "`repo'" == "" {
    display as error "Indique la ruta del repositorio o ejecute EE_desagregado.do primero."
    exit 198
}
capture estimates restore modelo_sur
if _rc {
    display as error "Ejecute EE_desagregado.do antes de este auxiliar, en la misma sesión."
    exit 301
}
confirm variable ln_C_norm S1 S2 ln_y1_norm ln_z6_norm t
assert e(sample)==1
local n = e(N)
capture log close ee_m3
log using "`repo'/Data/Comparacion_modelo3.log", text replace name(ee_m3)

* Contraste anidado de las 18 restricciones en el modelo completo.
local restr
forvalues i=3/6 {
    local restr `restr' ([ln_C_norm]ln_z`i'_norm_2=0)
    local restr `restr' ([ln_C_norm]ln_p1_norm_ln_z`i'_norm=0)
    local restr `restr' ([ln_C_norm]ln_p2_norm_ln_z`i'_norm=0)
    if `i'<6 {
        forvalues j=`=`i'+1'/6 {
            local restr `restr' ([ln_C_norm]ln_z`i'_norm_ln_z`j'_norm=0)
        }
    }
}
display as text "Wald conjunto: 18 términos excluidos"
test `restr'

* Modelo 3: conservar todos los efectos lineales, la translog de las
* cinco dimensiones centrales, interacciones físicas x controles,
* seis dummies y siete términos de cambio tecnológico.
local cost ln_y1_norm ln_p1_norm ln_p2_norm ///
    ln_y1_norm_2 ln_p1_norm_2 ln_p2_norm_2 ///
    ln_y1_norm_ln_p1_norm ln_y1_norm_ln_p2_norm ln_p1_norm_ln_p2_norm
local shares ln_p1_norm ln_p2_norm ln_y1_norm t ln_z1_norm ln_z2_norm
forvalues i=1/6 {
    local cost `cost' ln_z`i'_norm ln_y1_norm_ln_z`i'_norm
    if `i'<=2 {
        local cost `cost' ln_z`i'_norm_2 ln_p1_norm_ln_z`i'_norm ln_p2_norm_ln_z`i'_norm
        forvalues j=`=`i'+1'/6 {
            local cost `cost' ln_z`i'_norm_ln_z`j'_norm
        }
    }
}
local cost `cost' dummy_tar_gt_0 dummy_tar_gt_60 d_sup d_sub region_sierra region_selva ///
    t t2 ln_y1_norm_t ln_p1_norm_t ln_p2_norm_t ln_z1_norm_t ln_z2_norm_t
local k : word count `cost'
assert `k'+1 == 50
display as text "Modelo 3: parámetros libres = " `k'+1

* Restricciones de consistencia entre ecuación de costos y cuotas.
* Usar índices libres para no sobrescribir restricciones del modelo base.
local ids
forvalues m=1/2 {
    foreach term in _cons ln_p1_norm ln_p2_norm ln_y1_norm t ln_z1_norm ln_z2_norm {
        if "`term'"=="_cons" local cp ln_p`m'_norm
        else if "`term'"=="ln_p`m'_norm" local cp ln_p`m'_norm_2
        else if inlist("`term'","ln_p1_norm","ln_p2_norm") local cp ln_p1_norm_ln_p2_norm
        else if "`term'"=="ln_y1_norm" local cp ln_y1_norm_ln_p`m'_norm
        else if "`term'"=="t" local cp ln_p`m'_norm_t
        else local cp ln_p`m'_norm_`term'
        constraint free
        local c = r(free)
        constraint `c' _b[S`m':`term'] = _b[ln_C_norm:`cp']
        local ids `ids' `c'
    }
}
capture noisily sureg (ln_C_norm = `cost') (S1 = `shares') (S2 = `shares'), ///
    const(`ids') corr isure small dfk
local rc = _rc
if `rc' {
    foreach c of local ids {
        constraint drop `c'
    }
    estimates restore modelo_sur
    log close ee_m3
    exit `rc'
}
assert e(N)==`n'
assert e(sample)==1
capture estimates drop modelo_3
estimates store modelo_3

* Funciones Mata definidas fuera de los bucles de Stata.
* Las llamadas dentro del bucle se realizan con mata: en una sola línea.
capture mata: mata drop ee_m3_eig()
capture mata: mata drop ee_m3_ll()
mata:
void ee_m3_eig(string scalar gname, string rowvector svars, string scalar outvar)
{
    real matrix G, S
    real colvector v, q
    real scalar i
    G=st_matrix(gname)
    S=st_data(.,svars)
    v=J(rows(S),1,.)
    for (i=1;i<=rows(S);i++) {
        q=S[i,.]'
        if (sum(q:>=.)==0) {
            v[i]=max(symeigenvalues(G+q*q'-diag(q)))
        }
    }
    st_store(.,outvar,v)
}
real scalar ee_m3_ll(string rowvector rvars)
{
    real matrix E
    real scalar N
    E=st_data(.,rvars)
    N=rows(E)
    return(-N/2*(3*(1+ln(2*3.141592653589793))+ln(det(quadcross(E,E)/N))))
}
end

* Comparar los dos modelos con la misma muestra, sin cambiar las
* variables de trabajo. Indicadores evaluados solo con denominador positivo.
foreach model in modelo_sur modelo_3 {
    estimates restore `model'
    local npar = cond("`model'"=="modelo_sur",68,50)
    display as result "===== `model' ====="
    preserve
    tempvar py pc pa sy sc sa s1 s2 s3 eig mono_y mono_p conc conjunta cy er0 er1 er2 tc
    local eyexpr "_b[ln_C_norm:ln_y1_norm]+_b[ln_C_norm:ln_y1_norm_2]*ln_y1_norm+_b[ln_C_norm:ln_y1_norm_ln_p1_norm]*ln_p1_norm+_b[ln_C_norm:ln_y1_norm_ln_p2_norm]*ln_p2_norm+_b[ln_C_norm:ln_y1_norm_t]*t"
    forvalues i=1/6 {
        local eyexpr "`eyexpr'+_b[ln_C_norm:ln_y1_norm_ln_z`i'_norm]*ln_z`i'_norm"
    }
    forvalues i=1/2 {
        local zexpr`i' "_b[ln_C_norm:ln_z`i'_norm]+_b[ln_C_norm:ln_z`i'_norm_2]*ln_z`i'_norm+_b[ln_C_norm:ln_y1_norm_ln_z`i'_norm]*ln_y1_norm+_b[ln_C_norm:ln_z`i'_norm_t]*t"
        forvalues m=1/2 {
            local zexpr`i' "`zexpr`i''+_b[ln_C_norm:ln_p`m'_norm_ln_z`i'_norm]*ln_p`m'_norm"
        }
        forvalues j=1/6 {
            if `j'!=`i' {
                local lo=min(`i',`j')
                local hi=max(`i',`j')
                local zexpr`i' "`zexpr`i''+_b[ln_C_norm:ln_z`lo'_norm_ln_z`hi'_norm]*ln_z`j'_norm"
            }
        }
    }
    quietly predictnl double `py' = (`eyexpr'), se(`sy')
    quietly predictnl double `pc' = (`eyexpr')+(`zexpr1'), se(`sc')
    quietly predictnl double `pa' = (`eyexpr')+(`zexpr1')+(`zexpr2'), se(`sa')
    local crit = invnormal(.975)
    if e(df_r)>0 & e(df_r)<. local crit=invttail(e(df_r),.025)
    foreach ind in EPD ECD ES {
        local d `py'
        local se `sy'
        if "`ind'"=="ECD" {
            local d `pc'
            local se `sc'
        }
        if "`ind'"=="ES" {
            local d `pa'
            local se `sa'
        }
        tempvar inv
        quietly gen double `inv'=1/`d' if `d'>0 & `d'<.
        quietly summarize `inv', detail
        display as text "`ind': N=" r(N) " P10=" r(p10) " P50=" r(p50) " P90=" r(p90)
        quietly count if `inv'<. & `se'>0 & `se'<.
        local cls=r(N)
        quietly count if `inv'<. & `se'>0 & `se'<. & `d'-`crit'*`se'>1
        display as text "Deseconomías significativas: " r(N) " de " `cls' " (" %6.2f 100*r(N)/`cls' "%)"
    }

    * Participaciones estimadas y concavidad en precios.
    quietly predict double `s1', xb equation(S1)
    quietly predict double `s2', xb equation(S2)
    gen double `s3'=1-`s1'-`s2'
    gen byte `mono_y'=(`py'>=0) if !missing(`py')
    gen byte `mono_p'=(min(`s1',`s2',`s3')>=-1e-8) if !missing(`s1',`s2',`s3')
    gen double `eig'=.
    tempname G
    matrix `G'=J(3,3,0)
    matrix `G'[1,1]=_b[ln_C_norm:ln_p1_norm_2]
    matrix `G'[2,2]=_b[ln_C_norm:ln_p2_norm_2]
    matrix `G'[1,2]=_b[ln_C_norm:ln_p1_norm_ln_p2_norm]
    matrix `G'[2,1]=`G'[1,2]
    forvalues i=1/2 {
        matrix `G'[`i',3]=-`G'[`i',1]-`G'[`i',2]
        matrix `G'[3,`i']=`G'[`i',3]
    }
    matrix `G'[3,3]=-`G'[3,1]-`G'[3,2]
    mata: ee_m3_eig("`G'",("`s1'","`s2'","`s3'"),"`eig'")
    gen byte `conc'=(`eig'<=1e-8) if !missing(`eig')
    gen byte `conjunta'=(`mono_y' & `mono_p' & `conc') if !missing(`mono_y',`mono_p',`conc')
    foreach v in mono_y mono_p conc conjunta {
        quietly summarize ``v'', meanonly
        display as text "`v': " %6.2f 100*r(mean) "%"
    }

    * Criterios descriptivos de ajuste: log-verosimilitud gaussiana
    * evaluada en los coeficientes SUR con covarianza residual MLE.
    quietly predict double `cy', xb equation(ln_C_norm)
    gen double `er0'=ln_C_norm-`cy'
    gen double `er1'=S1-`s1'
    gen double `er2'=S2-`s2'
    tempname ll
    mata: st_numscalar("`ll'",ee_m3_ll(("`er0'","`er1'","`er2'")))
    display as text "LL gaussiana evaluada: " %12.4f scalar(`ll')
    display as text "AIC: " %12.4f (-2*scalar(`ll')+2*(`npar'+6))
    display as text "BIC: " %12.4f (-2*scalar(`ll')+ln(_N)*(`npar'+6))

    * Cambio tecnológico: mismas pruebas y convención de signos.
    test ([ln_C_norm]t=0) ([ln_C_norm]t2=0)
    test ([ln_C_norm]ln_p1_norm_t=0) ([ln_C_norm]ln_p2_norm_t=0)
    test ([ln_C_norm]ln_y1_norm_t=0) ([ln_C_norm]ln_z1_norm_t=0) ([ln_C_norm]ln_z2_norm_t=0)
    test ([ln_C_norm]t=0) ([ln_C_norm]t2=0) ([ln_C_norm]ln_p1_norm_t=0) ([ln_C_norm]ln_p2_norm_t=0) ([ln_C_norm]ln_y1_norm_t=0) ([ln_C_norm]ln_z1_norm_t=0) ([ln_C_norm]ln_z2_norm_t=0)
    gen double `tc'=-100*(_b[ln_C_norm:t]+_b[ln_C_norm:t2]*t+_b[ln_C_norm:ln_y1_norm_t]*ln_y1_norm+_b[ln_C_norm:ln_p1_norm_t]*ln_p1_norm+_b[ln_C_norm:ln_p2_norm_t]*ln_p2_norm+_b[ln_C_norm:ln_z1_norm_t]*ln_z1_norm+_b[ln_C_norm:ln_z2_norm_t]*ln_z2_norm)
    tabstat `tc', by(year) stat(mean)
    restore
}
estimates restore modelo_sur
foreach c of local ids {
    constraint drop `c'
}
log close ee_m3
display as result "Comparación terminada. Modelo principal y tablas no modificados."
