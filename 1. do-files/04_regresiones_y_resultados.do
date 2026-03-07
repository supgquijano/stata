/* ====================================================================
   ENTREGA FINAL — REPLICACIÓN BRECHA DE GÉNERO (URQUIDI ET AL., 2023)
   REGRESIONES Y RESULTADOS
   ====================================================================
   
   Estructura:
   
   PARTE A — Serie larga (1997-2022), Base 1: microdatos INEI crudos
             A.1  Blinder-Oaxaca estándar
             A.2  Ñopo sin bootstrap (con pesos)
   
   PARTE B — Análisis robusto (2007-2021), Base 2: datos con imputación
             B.1  Blinder-Oaxaca (log)
             B.2  Blinder-Oaxaca (niveles)
             B.3  Ñopo con pesos
             B.4  Ñopo con bootstrap (inferencia formal)
             B.5  OLS con dummy de género
   
   ==================================================================== */




*INSTALACIONES
*ssc install oaxaca, replace      // Descomposición Blinder-Oaxaca
*ssc install nopo, replace        // Descomposición de Ñopo
*ssc install kmatch, replace      // Dependencia de nopo (matching)
*ssc install moremata, replace    // Dependencia de kmatch (funciones matriciales)
*ssc install estout, replace      // Incluye esttab para tablas profesionales
*ssc install coefplot, replace    // Gráficos de coeficientes



/* ********************************************************************
   PARTE A — SERIE LARGA (1997-2022)
   Base: Enaho01A_500_1997_2022_subset.dta
   Variable dependiente: ln_salario_hora (nominal, sin imputar)
   Cobertura: 1997-2022, excluyendo 2004-2006
   ******************************************************************** */

capture mkdir "$output"

* ----------------------------------------------------------------------
* A.0  Preparación de Base 1
* ----------------------------------------------------------------------
use "$clean/Enaho01A_500_1997_2022_subset.dta", clear

* Año: string → numérico
destring año, replace
rename año year

* Salario por hora y logaritmo (ya deben existir, pero por si acaso)
capture drop salario_hora ln_salario_hora
gen salario_hora = ingtrabw / (p513t * 4.3)
gen ln_salario_hora = ln(salario_hora)


*Nivel educativo 

* Nivel educativo colapsado en 4 categorías (como en Base 2)
* p301a: 1=Sin nivel, 2=Primaria inc., 3=Primaria comp., 
*        4=Sec. inc., 5=Sec. comp., 6=Sup. no univ. inc., 
*        7=Sup. no univ. comp., 8=Sup. univ. inc., 
*        9=Sup. univ. comp., 10=Postgrado
gen nivel_educ = .
replace nivel_educ = 1 if p301a == 1                         // Sin nivel
replace nivel_educ = 2 if inrange(p301a, 2, 3)               // Primaria
replace nivel_educ = 3 if inrange(p301a, 4, 5)               // Secundaria
replace nivel_educ = 4 if inrange(p301a, 6, 10)              // Terciaria
label define niv_educ_lbl 1 "Sin nivel" 2 "Primaria" 3 "Secundaria" 4 "Terciaria"
label values nivel_educ niv_educ_lbl

* Generar dummies de variables categóricas
capture drop gaedu* gedad* rama* ocu* reg*
tab nivel_educ, gen(gaedu)

* Definir años a procesar (excluir 2004-2006 por problemas de datos)
local years_A
forvalues y = 1997/2022 {
    if inlist(`y', 2004, 2005, 2006) == 0  local years_A `years_A' `y'
}

* Guardar base preparada en memoria
tempfile base1_prep
save `base1_prep'


* ----------------------------------------------------------------------
* A.1  Blinder-Oaxaca — Serie larga
* ----------------------------------------------------------------------
tempname res_boa
postfile `res_boa' year group1 group2 diff expl unexp ///
    using "$output/A1_oaxaca_serie_larga.dta", replace

foreach y of local years_A {

    display "--- A.1 Oaxaca año `y' ---"

    preserve
    keep if year == `y'

    * Si fac500a no existe para algún año, crear peso uniforme
    capture confirm variable fac500a
    if _rc  gen fac500a = 1

    quietly oaxaca ln_salario_hora ///
        gaedu1-gaedu3 ///
        exp exp2 ///
        gedad1-gedad5 ///
        casado hay_menor6 cuenta_propia ///
        rama2-rama9 ///
        ocu2-ocu6 ///
        zona ///
        reg2-reg25 ///
        formal ///
        [pw=fac500a], by(mujer) pooled detail relax

    matrix B = e(b)
    post `res_boa' (`y') (B[1,1]) (B[1,2]) (B[1,3]) (B[1,4]) (B[1,5])

    restore
}

postclose `res_boa'

* Verificar
use "$output/A1_oaxaca_serie_larga.dta", clear
sort year
list, sep(0)

* ----------------------------------------------------------------------
* A.2  Ñopo — Serie larga (con pesos, sin bootstrap)
* ----------------------------------------------------------------------

use `base1_prep', clear

tempname res_nopo_a
postfile `res_nopo_a' year dt dnoex dex dceo dmaid ///
    using "$output/A2_nopo_serie_larga.dta", replace

foreach y of local years_A {

    display "--- A.2 Ñopo año `y' ---"

    preserve
    keep if year == `y'

    capture confirm variable fac500a
    if _rc  gen fac500a = 1

    quietly nopo decomp ln_salario_hora ///
        gaedu1-gaedu3 gedad1-gedad5 ///
        casado hay_menor6 cuenta_propia ///
        rama2-rama9 ocu2-ocu6 ///
        zona reg2-reg25 formal ///
        if year == `y' [pw=fac500a], by(hombre)

    matrix B = e(b)
    post `res_nopo_a' (`y') (B[1,1]) (B[1,2]) (B[1,3]) (B[1,4]) (B[1,5])

    restore
}

postclose `res_nopo_a'

use "$output/A2_nopo_serie_larga.dta", clear
sort year
list, sep(0)


/* ********************************************************************
   PARTE B — ANÁLISIS ROBUSTO (2007-2021)
   Base: enaho-2007-2021-Final-Replica.dta
   Variable dependiente: ln_salario_hora_imputado (con imputación INEI)
   Cobertura: 2007-2021
   ******************************************************************** */

* Variables explicativas para B-O (dummies individuales)
global pred_o educ_2 educ_3 educ_4 exp_pot exp_pot2 ///
    g_edad_1 g_edad_3 g_edad_4 g_edad_5 ///
    casado hay_menor6 cuenta_propia ///
    ciiu_1d_2-ciiu_1d_9 ocupacion_2-ocupacion_8 ///
    formal urbano region_2-region_25

* Variables explicativas para Ñopo (categóricas, no dummies)
global pred educ g_edad casado hay_menor6 cuenta_propia ///
    formal ciiu_1d ocupacion urbano region

local years_B 2007 2008 2009 2010 2011 2012 2013 2014 ///
              2015 2016 2017 2018 2019 2020 2021


* ----------------------------------------------------------------------
* B.1  Blinder-Oaxaca (log) — Robusto
* ----------------------------------------------------------------------

use "$modif/enaho-2007-2021-Final-Replica.dta", clear

tempname res_bob_ln
postfile `res_bob_ln' year group1_ln group2_ln diff_ln expl_ln unexp_ln ///
    using "$output/B1_oaxaca_log.dta", replace

foreach y of local years_B {

    display "--- B.1 Oaxaca-log año `y' ---"

    preserve
    keep if year == `y'

    quietly oaxaca ln_salario_hora_imputado ${pred_o} ///
        [pw=fac500a], by(mujer) pooled detail

    matrix B = e(b)
    post `res_bob_ln' (`y') (B[1,1]) (B[1,2]) (B[1,3]) (B[1,4]) (B[1,5])

    restore
}

postclose `res_bob_ln'

use "$output/B1_oaxaca_log.dta", clear
sort year
list, sep(0)


* ----------------------------------------------------------------------
* B.2  Blinder-Oaxaca (niveles) — Robusto
* ----------------------------------------------------------------------

use "$modif/enaho-2007-2021-Final-Replica.dta", clear

tempname res_bob_niv
postfile `res_bob_niv' year group1 group2 diff expl unexp ///
    using "$output/B2_oaxaca_niveles.dta", replace

foreach y of local years_B {

    display "--- B.2 Oaxaca-niveles año `y' ---"

    preserve
    keep if year == `y'

    quietly oaxaca salario_hora_imputado ${pred_o} ///
        [pw=fac500a], by(mujer) pooled detail

    matrix B = e(b)
    post `res_bob_niv' (`y') (B[1,1]) (B[1,2]) (B[1,3]) (B[1,4]) (B[1,5])

    restore
}

postclose `res_bob_niv'

use "$output/B2_oaxaca_niveles.dta", clear
sort year
list, sep(0)


* ----------------------------------------------------------------------
* B.3  Ñopo con pesos (sin bootstrap) — Robusto
* ----------------------------------------------------------------------

use "$modif/enaho-2007-2021-Final-Replica.dta", clear

tempname res_nopo_b
postfile `res_nopo_b' year dt dnoex dex dceo dmaid ///
    using "$output/B3_nopo_pesos.dta", replace

foreach y of local years_B {

    display "--- B.3 Ñopo-pesos año `y' ---"

    preserve
    keep if year == `y'

    quietly nopo decomp ln_salario_hora_imputado ${pred} ///
        if year == `y' [pw=fac500a], by(mujer)

    matrix B = e(b)
    post `res_nopo_b' (`y') (B[1,1]) (B[1,2]) (B[1,3]) (B[1,4]) (B[1,5])

    restore
}

postclose `res_nopo_b'

use "$output/B3_nopo_pesos.dta", clear
sort year
list, sep(0)


* ----------------------------------------------------------------------
* B.4  Ñopo con bootstrap — Inferencia formal
*      (Sin pesos, con 200 repeticiones para errores estándar)
* ----------------------------------------------------------------------

use "$modif/enaho-2007-2021-Final-Replica.dta", clear

foreach y of local years_B {

    display "--- B.4 Ñopo-bootstrap año `y' ---"

    preserve
    keep if year == `y'

    bootstrap, reps(200) seed(12345): ///
        nopo decomp ln_salario_hora_imputado ${pred} ///
        if year == `y', by(hombre)

    est store nopo_bs_`y'

    restore
}

* Tabla resumen de bootstrap para todos los años
esttab nopo_bs_2007 nopo_bs_2008 nopo_bs_2009 nopo_bs_2010 ///
       nopo_bs_2011 nopo_bs_2012 nopo_bs_2013 nopo_bs_2014 ///
       nopo_bs_2015 nopo_bs_2016 nopo_bs_2017 nopo_bs_2018 ///
       nopo_bs_2019 nopo_bs_2020 nopo_bs_2021, ///
       cells(b(fmt(3) star) se(par fmt(3))) ///
       starlevels(* 0.05 ** 0.01 *** 0.001) ///
       title("Descomposición de Ñopo con Bootstrap (2007-2021)") ///
       mtitles(2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020 2021)


* ----------------------------------------------------------------------
* B.5  OLS con dummy de género — Benchmark
*      Regresión pooled: ln(w) = α + δ·mujer + X·β + ε
*      El coeficiente δ es la brecha condicional de género
* ----------------------------------------------------------------------

use "$modif/enaho-2007-2021-Final-Replica.dta", clear

tempname res_ols
postfile `res_ols' year coef_mujer se_mujer pval_mujer n ///
    using "$output/B5_ols_dummy.dta", replace

	local years_B 2007 2008 2009 2010 2011 2012 2013 2014 ///
              2015 2016 2017 2018 2019 2020 2021
	
	
foreach y of local years_B {

    display "--- B.5 OLS año `y' ---"

    preserve
    keep if year == `y'

    quietly reg ln_salario_hora_imputado mujer ${pred_o} ///
        [pw=fac500a], robust

    * Extraer coeficiente de la dummy mujer
    scalar b_mujer  = _b[mujer]
    scalar se_mujer = _se[mujer]
    scalar p_mujer  = 2 * ttail(e(df_r), abs(b_mujer / se_mujer))
    scalar n_obs    = e(N)

    post `res_ols' (`y') (b_mujer) (se_mujer) (p_mujer) (n_obs)

    restore
}

postclose `res_ols'

use "$output/B5_ols_dummy.dta", clear
sort year
list, sep(0)


/* ********************************************************************
   MERGE FINAL — Consolidar resultados de B-O (Parte A y B)
   ******************************************************************** */

* Unir B.1 (log) y B.2 (niveles)
use "$output/B1_oaxaca_log.dta", clear
merge 1:1 year using "$output/B2_oaxaca_niveles.dta"
drop _merge

* Porcentajes correctos para niveles: diff/group2 × 100 (aditivos)
gen pct_total_niv    = (diff / group2) * 100
gen pct_expl_niv     = (expl / group2) * 100
gen pct_unexp_niv    = (unexp / group2) * 100

* Porcentaje para log: solo el total, (exp(diff_ln)-1)×100
gen pct_total_ln     = (exp(diff_ln) - 1) * 100

save "$output/B_oaxaca_consolidado.dta", replace
list year diff_ln expl_ln unexp_ln pct_total_ln ///
     diff expl unexp pct_total_niv pct_expl_niv pct_unexp_niv, sep(0)


display "========================================"
display "   EJECUCIÓN COMPLETA"
display "========================================"
display "Archivos generados en: $output/"
display "  A1_oaxaca_serie_larga.dta    — B-O 1997-2022"
display "  A2_nopo_serie_larga.dta      — Ñopo 1997-2022"
display "  B1_oaxaca_log.dta            — B-O log 2007-2021"
display "  B2_oaxaca_niveles.dta        — B-O niveles 2007-2021"
display "  B3_nopo_pesos.dta            — Ñopo pesos 2007-2021"
display "  B5_ols_dummy.dta             — OLS dummy 2007-2021"
display "  B_oaxaca_consolidado.dta     — Merge B1+B2 con %"
display "  + estimates nopo_bs_YYYY     — Ñopo bootstrap en memoria"
display "========================================"






* ====================================================================
   /*PARTE C — VISUALIZACIÓN, TABLAS Y GRÁFICOS
   
   ====================================================================
   
   C.1  Tablas exportadas con esttab
   C.2  Coefplots (obligatorio por rúbrica)
   C.3  Gráficos de evolución temporal
   C.4  Gráfico comparativo Oaxaca vs Ñopo
   */
  * ==================================================================== 
   


* ==============================================================
* C.1  TABLAS EXPORTADAS
* ==============================================================

* --------------------------------------------------------------
* C.1.1  Tabla B-O serie larga (Parte A) — log-points por año
* --------------------------------------------------------------
ssc install listtab
use "$output/A1_oaxaca_serie_larga.dta", clear

* Generar porcentajes: (exp(coef)-1)×100 solo para el total
gen pct_total = (exp(diff) - 1) * 100
gen pct_expl  = (exp(expl) - 1) * 100
gen pct_unexp = (exp(unexp) - 1) * 100

format diff expl unexp %9.4f
format pct_total pct_expl pct_unexp %9.1f

* Exportar como tabla
listtab year diff expl unexp pct_total using "$output/tabla_oaxaca_serie_larga.tex", ///
    rstyle(tabular) ///
    head("\begin{tabular}{ccccc}" "\hline" ///
         "Año & Total & Explicada & No explicada & Brecha (\%) \\" "\hline") ///
    foot("\hline" "\end{tabular}") replace

* Alternativa simple si no tienen listtab:
export delimited year diff expl unexp pct_total pct_expl pct_unexp ///
    using "$output/tabla_oaxaca_serie_larga.csv", replace


* --------------------------------------------------------------
* C.1.2  Tabla Ñopo bootstrap (Parte B.4) — con significancia
* --------------------------------------------------------------

* Los estimates ya están en memoria como nopo_bs_YYYY
* Exportar tabla completa con errores estándar y estrellas

esttab nopo_bs_2007 nopo_bs_2008 nopo_bs_2009 nopo_bs_2010 ///
       nopo_bs_2011 nopo_bs_2012 nopo_bs_2013 nopo_bs_2014 ///
       nopo_bs_2015 nopo_bs_2016 nopo_bs_2017 nopo_bs_2018 ///
       nopo_bs_2019 nopo_bs_2020 nopo_bs_2021 ///
    using "$output/tabla_nopo_bootstrap.tex", replace ///
    cells(b(fmt(3) star) se(par fmt(3))) ///
    starlevels(* 0.05 ** 0.01 *** 0.001) ///
    title("Descomposición de Ñopo con Bootstrap (2007-2021)") ///
    mtitles(2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020 2021) ///
    label booktabs

* También en formato pantalla para el log
esttab nopo_bs_2007 nopo_bs_2008 nopo_bs_2009 nopo_bs_2010 ///
       nopo_bs_2011 nopo_bs_2012 nopo_bs_2013 nopo_bs_2014 ///
       nopo_bs_2015 nopo_bs_2016 nopo_bs_2017 nopo_bs_2018 ///
       nopo_bs_2019 nopo_bs_2020 nopo_bs_2021, ///
    cells(b(fmt(3) star) se(par fmt(3))) ///
    starlevels(* 0.05 ** 0.01 *** 0.001) ///
    mtitles(2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020 2021)


* --------------------------------------------------------------
* C.1.3  Tabla OLS — coeficiente de dummy mujer por año
* --------------------------------------------------------------

use "$output/B5_ols_dummy.dta", clear
format coef_mujer se_mujer %9.4f
format pval_mujer %9.3f

* Generar estrellas
gen str3 stars = ""
replace stars = "***" if pval_mujer < 0.001
replace stars = "**"  if pval_mujer < 0.01  & pval_mujer >= 0.001
replace stars = "*"   if pval_mujer < 0.05  & pval_mujer >= 0.01

gen str15 coef_stars = string(coef_mujer, "%9.4f") + stars

list year coef_stars se_mujer n, sep(0)

export delimited year coef_mujer se_mujer pval_mujer n ///
    using "$output/tabla_ols_dummy.csv", replace


* ==============================================================
* C.2  COEFPLOTS (obligatorio)
* ==============================================================

* --------------------------------------------------------------
* C.2.1  Coefplot B-O parte explicada — Año 2022 (extensión)
* --------------------------------------------------------------

use `base1_prep', clear
keep if year == 2022

oaxaca ln_salario_hora ///
    gaedu1-gaedu3 ///
    exp exp2 ///
    gedad1-gedad5 ///
    casado hay_menor6 cuenta_propia ///
    rama2-rama9 ///
    ocu2-ocu6 ///
    zona ///
    reg2-reg25 ///
    formal ///
    [pw=fac500a], by(mujer) pooled detail relax

eststo oax_2022

coefplot oax_2022, ///
    keep(explained:gaedu1 explained:gaedu2 explained:gaedu3 ///
         explained:exp explained:exp2 ///
         explained:ocu2 explained:ocu3 explained:ocu4 ///
         explained:ocu5 explained:ocu6) ///
    xline(0, lcolor(red) lpattern(dash)) ///
    title("Descomposición Oaxaca-Blinder: Parte explicada (2022)") ///
    subtitle("Coeficientes con IC 95%") ///
    note("Fuente: Elaboración propia con microdatos ENAHO 2022") ///
    graphregion(color(white)) ///
    ci(95)

graph export "$output/coefplot_oaxaca_2022.png", replace width(2000)


* --------------------------------------------------------------
* C.2.2  Coefplot B-O parte explicada — Año 2007 (comparación)
* --------------------------------------------------------------

use `base1_prep', clear
keep if year == 2007

oaxaca ln_salario_hora ///
    gaedu1-gaedu3 ///
    exp exp2 ///
    gedad1-gedad5 ///
    casado hay_menor6 cuenta_propia ///
    rama2-rama9 ///
    ocu2-ocu6 ///
    zona ///
    reg2-reg25 ///
    formal ///
    [pw=fac500a], by(mujer) pooled detail relax

eststo oax_2007

coefplot oax_2007, ///
    keep(explained:gaedu1 explained:gaedu2 explained:gaedu3 ///
         explained:exp explained:exp2 ///
         explained:ocu2 explained:ocu3 explained:ocu4 ///
         explained:ocu5 explained:ocu6) ///
    xline(0, lcolor(red) lpattern(dash)) ///
    title("Descomposición Oaxaca-Blinder: Parte explicada (2007)") ///
    subtitle("Coeficientes con IC 95%") ///
    note("Fuente: Elaboración propia con microdatos ENAHO 2007") ///
    graphregion(color(white)) ///
    ci(95)

graph export "$output/coefplot_oaxaca_2007.png", replace width(2000)


* --------------------------------------------------------------
* C.2.3  Coefplot comparativo 2007 vs 2022
* --------------------------------------------------------------

coefplot oax_2007 oax_2022, ///
    keep(explained:gaedu1 explained:gaedu2 explained:gaedu3 ///
         explained:exp explained:exp2 ///
         explained:ocu2 explained:ocu3 explained:ocu4 ///
         explained:ocu5 explained:ocu6) ///
    xline(0, lcolor(red) lpattern(dash)) ///
    title("Evolución de factores explicativos: 2007 vs 2022") ///
    legend(order(2 "2007" 4 "2022")) ///
    graphregion(color(white))

graph export "$output/coefplot_comparativo_2007_2022.png", replace width(2000)


* ==============================================================
* C.3  GRÁFICOS DE EVOLUCIÓN TEMPORAL
* ==============================================================

* --------------------------------------------------------------
* C.3.1  Evolución B-O: total, explicada, no explicada (1998-2022)
*        Réplica del Gráfico 3 del paper
* --------------------------------------------------------------

use "$output/A1_oaxaca_serie_larga.dta", clear

* Convertir a porcentaje: (exp(coef)-1)×100
gen pct_total = (exp(diff) - 1) * 100
gen pct_expl  = (exp(expl) - 1) * 100
gen pct_unexp = (exp(unexp) - 1) * 100

twoway ///
    (line pct_total year, lcolor(navy) lwidth(medthick) lpattern(solid)) ///
    (line pct_expl year, lcolor(cranberry) lwidth(medthick) lpattern(solid)) ///
    (line pct_unexp year, lcolor(forest_green) lwidth(medthick) lpattern(solid)), ///
    legend(order(1 "Brecha total" 2 "Explicada" 3 "No explicada") ///
           rows(1) position(6)) ///
    title("Descomposición Blinder-Oaxaca: Evolución de la brecha salarial") ///
    subtitle("Variable dependiente: ln(salario por hora)") ///
    ytitle("Brecha (%)") xtitle("Año") ///
    xlabel(1998(2)2022, angle(45)) ///
    yline(0, lcolor(gs10) lpattern(dash)) ///
    note("Fuente: Elaboración propia con microdatos ENAHO 1998-2022." ///
         "Brecha (%) = (exp(coef) - 1) × 100.") ///
    graphregion(color(white))

graph export "$output/grafico_evolucion_oaxaca.png", replace width(2400)


* --------------------------------------------------------------
* C.3.2  Evolución Ñopo: 4 componentes (1998-2022)
*        Réplica del Gráfico 4 del paper
* --------------------------------------------------------------

use "$output/A2_nopo_serie_larga.dta", clear

* Convertir a porcentaje del salario promedio mujeres
* Ñopo reporta en log-points, convertimos igual
gen pct_total = dt * 100
gen pct_noexp = dnoex * 100
gen pct_ceo   = dceo * 100
gen pct_maid  = dmaid * 100
gen pct_expl  = dex * 100

* Excluir 1997 si sale anómalo
drop if year == 1997

twoway ///
    (line pct_total year, lcolor(navy) lwidth(medthick)) ///
    (line pct_noexp year, lcolor(cranberry) lwidth(medthick)) ///
    (line pct_ceo year, lcolor(dkorange) lwidth(medium) lpattern(dash)) ///
    (line pct_maid year, lcolor(purple) lwidth(medium) lpattern(dash)) ///
    (line pct_expl year, lcolor(forest_green) lwidth(medium) lpattern(shortdash)), ///
    legend(order(1 "Total" 2 "No explicada" 3 "CEO Effect" ///
                 4 "Maid Effect" 5 "Explicada") ///
           rows(2) position(6)) ///
    title("Descomposición de Ñopo: Evolución de componentes") ///
    subtitle("Variable dependiente: ln(salario por hora)") ///
    ytitle("Brecha (log-points × 100)") xtitle("Año") ///
    xlabel(1998(2)2022, angle(45)) ///
    yline(0, lcolor(gs10) lpattern(dash)) ///
    note("Fuente: Elaboración propia con microdatos ENAHO 1998-2022.") ///
    graphregion(color(white))

graph export "$output/grafico_evolucion_nopo.png", replace width(2400)


* --------------------------------------------------------------
* C.3.3  Evolución OLS: coeficiente de dummy mujer (2007-2021)
* --------------------------------------------------------------

use "$output/B5_ols_dummy.dta", clear

* Generar IC 95%
gen ci_lo = coef_mujer - 1.96 * se_mujer
gen ci_hi = coef_mujer + 1.96 * se_mujer

twoway ///
    (rarea ci_lo ci_hi year, color(navy%20) lwidth(none)) ///
    (line coef_mujer year, lcolor(navy) lwidth(medthick)) ///
    (scatter coef_mujer year, mcolor(navy) msize(small)), ///
    legend(off) ///
    title("Brecha salarial condicional: Coeficiente OLS de mujer") ///
    subtitle("ln(salario/hora) = α + δ·Mujer + Xβ + ε") ///
    ytitle("Coeficiente δ (log-points)") xtitle("Año") ///
    xlabel(2007(1)2021, angle(45)) ///
    yline(0, lcolor(red) lpattern(dash)) ///
    note("Fuente: Elaboración propia. Errores robustos. Banda = IC 95%.") ///
    graphregion(color(white))

graph export "$output/grafico_ols_dummy.png", replace width(2000)


* ==============================================================
* C.4  GRÁFICO COMPARATIVO: OAXACA vs ÑOPO
* ==============================================================

use "$output/A1_oaxaca_serie_larga.dta", clear
rename diff oax_total
keep year oax_total

merge 1:1 year using "$output/A2_nopo_serie_larga.dta"
drop _merge
rename dt nopo_total

* Excluir 1997 si Ñopo anómalo
drop if year == 1997

twoway ///
    (line oax_total year, lcolor(navy) lwidth(medthick)) ///
    (line nopo_total year, lcolor(cranberry) lwidth(medthick) lpattern(dash)), ///
    legend(order(1 "Blinder-Oaxaca" 2 "Ñopo") rows(1) position(6)) ///
    title("Brecha salarial de género: Oaxaca vs Ñopo (1998-2022)") ///
    ytitle("Brecha total (log-points)") xtitle("Año") ///
    xlabel(1998(2)2022, angle(45)) ///
    yline(0, lcolor(gs10) lpattern(dash)) ///
    note("Fuente: Elaboración propia con microdatos ENAHO.") ///
    graphregion(color(white))

graph export "$output/grafico_oaxaca_vs_nopo.png", replace width(2000)


* ==============================================================
* C.5  TABLA COMPARATIVA: PAPER vs REPLICACIÓN (para el informe)
* ==============================================================

* Esta tabla se construye manualmente en LaTeX/Word con los datos de:
*   - Paper: Cuadro 3 de Urquidi et al. (2023)
*   - Replicación: A1_oaxaca_serie_larga.dta
* Aquí exportamos nuestros datos en formato listo para copiar

use "$output/A1_oaxaca_serie_larga.dta", clear
gen pct_total = (exp(diff) - 1) * 100
gen pct_expl  = (exp(expl) - 1) * 100
gen pct_unexp = (exp(unexp) - 1) * 100
format pct_* %9.1f
format diff expl unexp %9.4f

export delimited year diff expl unexp pct_total pct_expl pct_unexp ///
    using "$output/para_tabla_comparativa.csv", replace

display "=== Datos para tabla comparativa Paper vs Replicación ==="
list year diff expl unexp pct_total, sep(0)


display "========================================"
display "   PARTE C COMPLETA"
display "========================================"
display "Tablas generadas:"
display "  tabla_oaxaca_serie_larga.csv/.tex"
display "  tabla_nopo_bootstrap.tex"
display "  tabla_ols_dummy.csv"
display "  para_tabla_comparativa.csv"
display ""
display "Gráficos generados:"
display "  coefplot_oaxaca_2022.png"
display "  coefplot_oaxaca_2007.png"
display "  coefplot_comparativo_2007_2022.png"
display "  grafico_evolucion_oaxaca.png"
display "  grafico_evolucion_nopo.png"
display "  grafico_ols_dummy.png"
display "  grafico_oaxaca_vs_nopo.png"
display "========================================"

