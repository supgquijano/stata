/*==============================================================================
  PROYECTO DE REPLICACIÓN: Brecha de género en los ingresos laborales en Perú
  Artículo: "Brecha de género en los ingresos laborales en Perú: un análisis 
            de su evolución en el periodo 1997-2021"
  Autores:  Urquidi, Chalup y Serrate (IDB-TN-2808, noviembre 2023)
  
  Curso:    Laboratorio de Econometría - STATA (Semestre 2026-0)
  Profesora: Sharon Espinoza
  
  Fuente de datos: ENAHO (Encuesta Nacional de Hogares), INEI
  Período:  1997-2021
  Módulos:  500 (Empleo e Ingresos), 200 (Características del hogar),
            300 (Educación), 100 (Vivienda), Sumaria
			
  Descripción 03_descriptivos_tablas: Este do-file es la continuación de 01 y 02. En esta parte se realizan las estadísticas, tablas y gráficos descriptivos utilizados para el informe de replicación.
  
  Fecha de última modificación: 26/02/2026
==============================================================================*/

use "$clean\Enaho01A_500_1997_2022_subset.dta", replace

/*==============================================================================
  23. PARA LAS ESTADÍSTICAS DESCRIPTIVAS (TABLAS Y GRÁFICOS)
==============================================================================*/

* Summarize
putexcel set "$tables/resumen.xlsx", sheet("summarize") replace
putexcel A1=("Variable") B1=("Mean") C1=("SD") D1=("Min") E1=("Max") F1=("N")

summarize salario_hora
putexcel A2=("salario_hora") B2=(r(mean)) C2=(r(sd)) D2=(r(min)) E2=(r(max)) F2=(r(N))

summarize p207
putexcel A3=("p207") B3=(r(mean)) C3=(r(sd)) D3=(r(min)) E3=(r(max)) F3=(r(N))

summarize p208a
putexcel A4=("p208a") B4=(r(mean)) C4=(r(sd)) D4=(r(min)) E4=(r(max)) F4=(r(N))

summarize p301a
putexcel A5=("educ") B5=(r(mean)) C5=(r(sd)) D5=(r(min)) E5=(r(max)) F5=(r(N))

summarize p505
putexcel A6=("p505") B6=(r(mean)) C6=(r(sd)) D6=(r(min)) E6=(r(max)) F6=(r(N))

summarize p513t
putexcel A7=("p513t") B7=(r(mean)) C7=(r(sd)) D7=(r(min)) E7=(r(max)) F7=(r(N))

summarize p523
putexcel A8=("p523") B8=(r(mean)) C8=(r(sd)) D8=(r(min)) E8=(r(max)) F8=(r(N))

* Tabstat
tabstat salario_hora p208a p513t, statistics(mean sd min max n) columns(statistics) save
matrix T = r(StatTotal)
putexcel set "$tables/resumen.xlsx", sheet("tabstat") modify
putexcel A1=matrix(T), names



*-----------------------------------------------------

* General
preserve
collapse (mean) salario_hora [pw=fac500a], by(año p207)
reshape wide salario_hora, i(año) j(p207)
gen ratio_mujer_hombre = salario_hora2 / salario_hora1
asdoc list año salario_hora1 salario_hora2 ratio_mujer_hombre, ///
    title(Tabla 1: Brecha Salarial General) save($tables/brecha_salarial_general.doc) replace
restore


*Evolución de la brecha en gráfico
preserve
collapse (mean) salario_hora [pw=fac500a], by(año p207)
reshape wide salario_hora, i(año) j(p207)

* para que se vea como porcentaje (ej. 80%)
gen ratio_mujer_hombre = (salario_hora2 / salario_hora1) * 100

twoway (connected ratio_mujer_hombre año, ///
    lcolor(navy) mcolor(navy) msymbol(O) msize(medium) lwidth(medthick) ///
    mlabel(ratio_mujer_hombre) mlabformat(%2.0f) mlabposition(12) mlabcolor(black) mlabgap(vsmall)), ///
    title("Evolución de la Brecha Salarial General", size(medium) color(black)) ///
    subtitle("Salario promedio por hora de la mujer como % del salario del hombre", size(small)) ///
    ytitle("Ratio Mujer/Hombre (%)", size(small)) ///
    xtitle("Año", size(small)) ///
    ylabel(50(10)110, format(%2.0f) angle(0) glcolor(gs14)) ///
    xlabel(1997(1)2021, angle(45)) ///

graph export "$graphs/evolucion_brecha.png", as(png) replace width(2000)

restore

*----------------------------------------


*-----------------------------------------
* Por grupo de edad
preserve
collapse (mean) salario_hora [pw=fac500a], by(año g_edad p207)
reshape wide salario_hora, i(año g_edad) j(p207)
gen ratio_mujer_hombre = salario_hora2 / salario_hora1
keep año g_edad ratio_mujer_hombre
reshape wide ratio_mujer_hombre, i(año) j(g_edad)
label var año "Anio"
    label var ratio_mujer_hombre1 "15-25 años"
    label var ratio_mujer_hombre2 "26-35 años"
    label var ratio_mujer_hombre3 "36-45 años"
    label var ratio_mujer_hombre4 "46-55 años"
    label var ratio_mujer_hombre5 "56-65 años"
asdoc list año ratio_mujer_hombre1 ratio_mujer_hombre2 ratio_mujer_hombre3 ratio_mujer_hombre4 ratio_mujer_hombre5, ///
        title(Tabla 2: Brecha Salarial por Grupo de Edad) ///
        save($tables/brecha_salarial_porgrupodeedad.doc) ///
        dec(3) label replace
restore
*------------------------------------------


*------------------------------------------
* Por zona
capture confirm string variable zona
if !_rc {
    encode zona, gen(zona_num)
}
else {
    capture gen zona_num = zona
}
label define lbl_zona 0 "Rural" 1 "Urbano", replace
label values zona_num lbl_zona

preserve

collapse (mean) salario_hora [pw=fac500a], by(año zona_num p207)
reshape wide salario_hora, i(año zona_num) j(p207)
gen ratio_mujer_hombre = salario_hora2 / salario_hora1

keep año zona_num ratio_mujer_hombre

reshape wide ratio_mujer_hombre, i(año) j(zona_num)

label var año "Año"
label var ratio_mujer_hombre0 "Rural"
label var ratio_mujer_hombre1 "Urbano"

asdoc list año ratio_mujer_hombre0 ratio_mujer_hombre1, ///
    title(Tabla 3: Brecha Salarial por Zona) ///
    save($tables/brecha_salarial_porzonaa.doc) ///
    dec(3) label replace

restore
*---------------------------------------------


*---------------------------------------------
*por región
capture confirm string variable region
if !_rc {
    encode region, gen(region_num)
}
else {
    capture gen region_num = region
}
preserve
	tab region, gen(region_num)
    collapse (mean) salario_hora [pw=fac500a], by(año region_num p207)
    reshape wide salario_hora, i(año region_num) j(p207)
    gen ratio = salario_hora2 / salario_hora1
    keep año region_num ratio
    
    * Etiquetas de departamento
    cap label define reg_lb 1 "Amazonas" 2 "Ancash" 3 "Apurimac" 4 "Arequipa" 5 "Ayacucho" ///
        6 "Cajamarca" 7 "Callao" 8 "Cusco" 9 "Huancavelica" 10 "Huanuco" 11 "Ica" ///
        12 "Junin" 13 "La_Libertad" 14 "Lambayeque" 15 "Lima" 16 "Loreto" ///
        17 "Madre_de_Dios" 18 "Moquegua" 19 "Pasco" 20 "Piura" 21 "Puno" ///
        22 "San_Martin" 23 "Tacna" 24 "Tumbes" 25 "Ucayali", replace
    cap label values region_num reg_lb
    
    decode region_num, gen(reg_name)
    drop region_num
    replace reg_name = subinstr(reg_name, " ", "_", .)
    
    reshape wide ratio, i(año) j(reg_name) string
    rename r* *
    
    asdoc list año *, title(Tabla 4: Brecha Salarial por Region) ///
        save($tables/brecha_salarial_porregion1.doc) dec(3) label replace fs(8)
restore


* Por sector económico
capture confirm string variable ciiu_1d
if !_rc {
    encode ciiu_1d, gen(ciiu_num)
}
else {
    gen ciiu_num = ciiu_1d
}

/*
preserve
collapse (mean) salario_hora [pw=fac500a], by(año ciiu_num p207)
reshape wide salario_hora, i(año ciiu_num) j(p207)
gen ratio_mujer_hombre = salario_hora2 / salario_hora1
list ciiu_num año salario_hora1 salario_hora2 ratio_mujer_hombre, sepby(ciiu_num)
restore
*/

label define ciiu_lb 1 "Agri_Caza_Silv" 2 "Mineria" 3 "Manufactura" ///
    4 "Elec_Gas_Agua" 5 "Construccion" 6 "Comercio_Rest" ///
    7 "Transporte" 8 "Financiero" 9 "Servicios_Soc"
label values ciiu_num ciiu_lb

preserve
    collapse (mean) salario_hora [pw=fac500a], by(año ciiu_num p207)
    
    reshape wide salario_hora, i(año ciiu_num) j(p207)
    
    gen r = salario_hora2 / salario_hora1
    keep año ciiu_num r
    
    decode ciiu_num, gen(sector_name)
    drop ciiu_num
    drop if missing(sector_name)
    
    reshape wide r, i(año) j(sector_name) string
    rename r* *
    
    * Exportar a Word
    asdoc list *, title(Tabla 5: Brecha Salarial por Sector Económico) ///
        save($tables/brecha_porsectoreconomico.doc) dec(3) label replace fs(7)
restore


* Por educación
capture confirm string variable p301a
if !_rc {
    encode educ, gen(educ_num)
}
else {
    gen educ_num = p301a
}

preserve
    * Filtro inicial basado en tu tabulación
    drop if p301a >= 99 | missing(p301a)
    
    collapse (mean) salario_hora [pw=fac500a], by(año p301a p207)
    reshape wide salario_hora, i(año p301a) j(p207)
    gen r = salario_hora2 / salario_hora1
    keep año p301a r
    
    * Etiquetas cortas para evitar el error de 32 caracteres
    label define ed_lb 1 "Sin_Nivel" 2 "Inicial" 3 "Prim_Inc" 4 "Prim_Comp" ///
        5 "Sec_Inc" 6 "Sec_Comp" 7 "Sup_NoUniv_Inc" 8 "Sup_NoUniv_Comp" ///
        9 "Sup_Univ_Inc" 10 "Sup_Univ_Comp" 11 "Postgrado" 12 "Basica_Esp"
    label values p301a ed_lb
    
    decode p301a, gen(educ_name)
    drop p301a
    
    reshape wide r, i(año) j(educ_name) string
    rename r* *
    rename año Anio
    
    asdoc list *, title(Tabla 6: Brecha Salarial por Nivel Educativo) ///
        save($tables/brecha_educacion.doc) dec(3) replace fs(7)
restore

* Por ocupación
capture confirm string variable ocupacion
if !_rc {
    encode ocupacion, gen(ocupacion_num)
}
else {
    gen ocupacion_num = ocupacion
}


preserve
    drop if missing(ocupacion)
    
    collapse (mean) salario_hora [pw=fac500a], by(año ocupacion p207)
    reshape wide salario_hora, i(año ocupacion) j(p207)
    gen r = salario_hora2 / salario_hora1
    keep año ocupacion r
    
    * Etiquetas cortas para ocupación
    label define oc_lb 1 "Prof_Tec" 2 "Director" 3 "Admin" 4 "Vendedores" ///
        5 "Servicios" 6 "Agricola" 7 "Obreros" 8 "FFAA"
    label values ocupacion oc_lb
    
    decode ocupacion, gen(ocup_name)
    drop ocupacion
    
    reshape wide r, i(año) j(ocup_name) string
    rename r* *
    rename año Anio
    
    asdoc list *, title(Tabla 7: Brecha Salarial por Ocupación) ///
        save($tables/brecha_ocupacion.doc) dec(3) replace fs(7)
restore

********************************************************************************
** 4.1. Gráficos descriptivos
********************************************************************************

* Histograma del salario por hora con curva de densidad
gen log_salario = log(salario_hora)

histogram log_salario, width(0.1) percent ///
    addplot(kdensity log_salario, lcolor(red) lwidth(medium)) ///
    title("Distribución logarítmica del salario por hora") ///
    xtitle("Log del salario por hora") ///
    ytitle("Porcentaje") ///
    name(hist_salario_log, replace)

* Gráfico de dispersión salario vs edad con línea de ajuste
twoway (scatter salario_hora p208a if salario_hora < 100, ///
            msymbol(o) mcolor(gs8) legend(off)) ///
       (lfit salario_hora p208a if salario_hora < 100, ///
            lcolor(red) lwidth(medium) legend(label(2 "Línea de ajuste"))), ///
       title("Salario por hora vs Edad con línea de ajuste") ///
       xtitle("Edad (años)") ///
       ytitle("Salario por hora (S/)") ///
       ylabel(0(10)100, format(%9.0f) grid) ///
       xlabel(15(5)65) ///
       name(scatter_salario_edad, replace)

* Promedio de horas trabajadas por sexo con línea de media general
summarize p513t
local media_horas = r(mean)

graph bar (mean) p513t, over(p207) ///
    blabel(bar, format(%9.1f)) ///
    yline(`media_horas', lcolor(red) lpattern(dash) lwidth(medium)) ///
    title("Horas trabajadas promedio por sexo con línea de media") ///
    ytitle("Horas semanales") ///
    bargap(30) ///
    name(bar_horas, replace)

* Gráfico de barras: Proporción de trabajadores no remunerados en su ocupación principal por sexo
graph bar (mean) p523, over(p207) ///
    blabel(bar, format(%9.2f)) ///
    title("Proporción de trabajadores no remunerados por sexo") ///
    ytitle("Proporción (%)") ///
    name(bar_no_remunerado, replace)
	

	/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////7
	* Instalación 
* ssc install estout

* Filtrar años de interés para que la tabla no sea infinita (opcional)
preserve
keep if inlist(año, 2004, 2010, 2015, 2021) // Ajusta a tus años

* Preparamos los datos por grupos
estpost tabstat p208a ingtra_n salario_hora, by(año) statistics(mean) columns(statistics)

* Generamos la tabla
esttab . using "Tabla_Promedios.rtf", replace ///
    main(mean) aux(sd) ///  <- Aquí puedes poner la Desviación Estándar abajo si quieres
    cells("mean(fmt(2))") ///
    nomtitle nonumber label ///
    title("Evolución de Edad e Ingresos") ///
    addnotes("Fuente: ENAHO 2004-2021")
restore

********************************************************************************
** 4.2. Exportación de gráficos
********************************************************************************

graph export "$graphs/hist_salario_log.png", name(hist_salario_log) replace
graph export "$graphs/scatter_salario_edad.png", name(scatter_salario_edad) replace
graph export "$graphs/bar_horas.png", name(bar_horas) replace
graph export "$graphs/bar_no_remunerado.png", name(bar_no_remunerado) replace


*********************************************
*********************************************
* Para la comparación de descriptivos
*********************************************
*********************************************

*----------por zona (urbano vs rural)-------------------
capture destring año, replace

preserve
* cálculo de porcentajes (2013-2021)
//Se utiliza un rango acortado de los años para no saturar el informe y observar la tendencia de los últimos años

keep if año >= 2013 & año <= 2021
collapse (sum) poblacion = fac500a, by(año zona_num p207)
bysort año p207: egen total_sexo = sum(poblacion)
gen pct = round((poblacion / total_sexo) * 100)

* extraer los datos limpios
forval z = 0/1 {
    local fila`z' ""
    forval y = 2013/2021 {
        forval s = 1/2 { // 1=H, 2=M
            summ pct if zona_num == `z' & año == `y' & p207 == `s', meanonly
            if r(N) > 0 {
                local val : display %2.0f r(mean)
                local val = trim("`val'")
                local fila`z' "`fila`z'' & `val'"
            }
            else {
                local fila`z' "`fila`z'' & ." 
            }
        }
    }
}

* código para exportar el archivo en .tex:
capture file close mi_tabla
file open mi_tabla using "$tables/descriptivos-por-zona.tex", write replace

file write mi_tabla "\begin{table}[htbp]" _n
file write mi_tabla "\centering" _n
file write mi_tabla "\caption{Distribución de la población por zona (\%)}" _n

* 1 columna a la izquierda (l) y 18 columnas centradas (c)
file write mi_tabla "\begin{tabular}{l *{18}{c}}" _n

file write mi_tabla "\toprule" _n
file write mi_tabla " & \multicolumn{2}{c}{2013} & \multicolumn{2}{c}{2014} & \multicolumn{2}{c}{2015} & \multicolumn{2}{c}{2016} & \multicolumn{2}{c}{2017} & \multicolumn{2}{c}{2018} & \multicolumn{2}{c}{2019} & \multicolumn{2}{c}{2020} & \multicolumn{2}{c}{2021} \\" _n

* Rayitas divisorias para todas las columnas (del 2 al 19)
file write mi_tabla "\cmidrule(lr){2-3} \cmidrule(lr){4-5} \cmidrule(lr){6-7} \cmidrule(lr){8-9} \cmidrule(lr){10-11} \cmidrule(lr){12-13} \cmidrule(lr){14-15} \cmidrule(lr){16-17} \cmidrule(lr){18-19}" _n

file write mi_tabla "Zona & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M \\" _n
file write mi_tabla "\midrule" _n

* Pegamos las filas calculadas
file write mi_tabla "Rural `fila0' \\" _n
file write mi_tabla "Urbano `fila1' \\" _n
file write mi_tabla "\bottomrule" _n
file write mi_tabla "\end{tabular}" _n
file write mi_tabla "\end{table}" _n

file close mi_tabla
restore


*----------por grupos de edad -------------------*
capture destring año, replace

preserve

*cálculo de porcentajes
keep if año >= 2013 & año <= 2021
drop if missing(g_edad)

collapse (sum) poblacion = fac500a, by(año g_edad p207)
bysort año p207: egen total_sexo = sum(poblacion)
gen pct = round((poblacion / total_sexo) * 100)

* Datos limpios
forval z = 1/5 {
    local fila`z' ""
    forval y = 2013/2021 {
        forval s = 1/2 { // 1=H, 2=M
            * Extraemos según g_edad
            summ pct if g_edad == `z' & año == `y' & p207 == `s', meanonly
            if r(N) > 0 {
                local val : display %2.0f r(mean)
                local val = trim("`val'")
                local fila`z' "`fila`z'' & `val'"
            }
            else {
                local fila`z' "`fila`z'' & 0" 
            }
        }
    }
}

* código para exportar el archivo en .tex:
capture file close tabla_edad
file open tabla_edad using "$tables/descriptivos-por-g-edad.tex", write replace

file write tabla_edad "\begin{table}[htbp]" _n
file write tabla_edad "\centering" _n
file write tabla_edad "\caption{Distribución de la población por grupos de edad (\%)}" _n

* 1 columna a la izquierda (Edad) y 18 columnas centradas
file write tabla_edad "\begin{tabular}{l *{18}{c}}" _n
file write tabla_edad "\toprule" _n
file write tabla_edad " & \multicolumn{2}{c}{2013} & \multicolumn{2}{c}{2014} & \multicolumn{2}{c}{2015} & \multicolumn{2}{c}{2016} & \multicolumn{2}{c}{2017} & \multicolumn{2}{c}{2018} & \multicolumn{2}{c}{2019} & \multicolumn{2}{c}{2020} & \multicolumn{2}{c}{2021} \\" _n
file write tabla_edad "\cmidrule(lr){2-3} \cmidrule(lr){4-5} \cmidrule(lr){6-7} \cmidrule(lr){8-9} \cmidrule(lr){10-11} \cmidrule(lr){12-13} \cmidrule(lr){14-15} \cmidrule(lr){16-17} \cmidrule(lr){18-19}" _n
file write tabla_edad "Grupo de Edad & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M \\" _n
file write tabla_edad "\midrule" _n

* Pegamos las 5 filas con las etiquetas
file write tabla_edad "15-25 años `fila1' \\" _n
file write tabla_edad "26-35 años `fila2' \\" _n
file write tabla_edad "36-45 años `fila3' \\" _n
file write tabla_edad "46-55 años `fila4' \\" _n
file write tabla_edad "56-65 años `fila5' \\" _n

file write tabla_edad "\bottomrule" _n
file write tabla_edad "\end{tabular}" _n
file write tabla_edad "\end{table}" _n

file close tabla_edad

restore


*----------por informalidad----------------------
capture destring año, replace
preserve

* 1. Filtro y limpieza (quitamos los missing que viste en tu codebook)
keep if año >= 2013 & año <= 2021
drop if missing(ocupinf)

* 2. Cálculo de porcentajes
collapse (sum) poblacion = fac500a, by(año ocupinf p207)
bysort año p207: egen total_sexo = sum(poblacion)
gen pct = round((poblacion / total_sexo) * 100)

* 3. Extraer los datos (1=Informal, 2=Formal)
forval z = 1/2 {
    local fila`z' ""
    forval y = 2013/2021 {
        forval s = 1/2 { // 1=H, 2=M
            summ pct if ocupinf == `z' & año == `y' & p207 == `s', meanonly
            if r(N) > 0 {
                local val : display %2.0f r(mean)
                local val = trim("`val'")
                local fila`z' "`fila`z'' & `val'"
            }
            else {
                local fila`z' "`fila`z'' & 0" 
            }
        }
    }
}

* 4. Escribir el .tex
capture file close tabla_ocupinf
file open tabla_ocupinf using "$tables/descriptivos-por-ocupinf.tex", write replace

file write tabla_ocupinf "\begin{table}[htbp]" _n
file write tabla_ocupinf "\centering" _n
file write tabla_ocupinf "\caption{Distribución de la población por formalidad (\%)}" _n
file write tabla_ocupinf "\begin{tabular}{l *{18}{c}}" _n
file write tabla_ocupinf "\toprule" _n
file write tabla_ocupinf " & \multicolumn{2}{c}{2013} & \multicolumn{2}{c}{2014} & \multicolumn{2}{c}{2015} & \multicolumn{2}{c}{2016} & \multicolumn{2}{c}{2017} & \multicolumn{2}{c}{2018} & \multicolumn{2}{c}{2019} & \multicolumn{2}{c}{2020} & \multicolumn{2}{c}{2021} \\" _n
file write tabla_ocupinf "\cmidrule(lr){2-3} \cmidrule(lr){4-5} \cmidrule(lr){6-7} \cmidrule(lr){8-9} \cmidrule(lr){10-11} \cmidrule(lr){12-13} \cmidrule(lr){14-15} \cmidrule(lr){16-17} \cmidrule(lr){18-19}" _n
file write tabla_ocupinf "Situación & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M \\" _n
file write tabla_ocupinf "\midrule" _n

* Pegamos las filas
file write tabla_ocupinf "Informal `fila1' \\" _n
file write tabla_ocupinf "Formal `fila2' \\" _n

file write tabla_ocupinf "\bottomrule" _n
file write tabla_ocupinf "\end{tabular}" _n
file write tabla_ocupinf "\end{table}" _n

file close tabla_ocupinf

restore



*-----------por cuenta_propia--------------*
preserve

* 1. Filtro y limpieza
keep if año >= 2013 & año <= 2021
drop if missing(cuenta_propia)

* 2. Cálculo de porcentajes
collapse (sum) poblacion = fac500a, by(año cuenta_propia p207)
bysort año p207: egen total_sexo = sum(poblacion)
gen pct = round((poblacion / total_sexo) * 100)

* 3. Extraer los datos (0=No cuenta propia, 1=Cuenta propia)
forval z = 0/1 {
    local fila`z' ""
    forval y = 2013/2021 {
        forval s = 1/2 { // 1=H, 2=M
            summ pct if cuenta_propia == `z' & año == `y' & p207 == `s', meanonly
            if r(N) > 0 {
                local val : display %2.0f r(mean)
                local val = trim("`val'")
                local fila`z' "`fila`z'' & `val'"
            }
            else {
                local fila`z' "`fila`z'' & 0" 
            }
        }
    }
}

* 4. Escribir el .tex
capture file close tabla_cuenta
file open tabla_cuenta using "$tables/descriptivos-por-cuenta_propia.tex", write replace

file write tabla_cuenta "\begin{table}[htbp]" _n
file write tabla_cuenta "\centering" _n
file write tabla_cuenta "\caption{Distribución de la población por tipo de trabajo (Independiente) (\%)}" _n
file write tabla_cuenta "\begin{tabular}{l *{18}{c}}" _n
file write tabla_cuenta "\toprule" _n
file write tabla_cuenta " & \multicolumn{2}{c}{2013} & \multicolumn{2}{c}{2014} & \multicolumn{2}{c}{2015} & \multicolumn{2}{c}{2016} & \multicolumn{2}{c}{2017} & \multicolumn{2}{c}{2018} & \multicolumn{2}{c}{2019} & \multicolumn{2}{c}{2020} & \multicolumn{2}{c}{2021} \\" _n
file write tabla_cuenta "\cmidrule(lr){2-3} \cmidrule(lr){4-5} \cmidrule(lr){6-7} \cmidrule(lr){8-9} \cmidrule(lr){10-11} \cmidrule(lr){12-13} \cmidrule(lr){14-15} \cmidrule(lr){16-17} \cmidrule(lr){18-19}" _n
file write tabla_cuenta "Tipo & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M & H & M \\" _n
file write tabla_cuenta "\midrule" _n

* Pegamos las filas (0 va primero, luego el 1)
file write tabla_cuenta "No cuenta propia `fila0' \\" _n
file write tabla_cuenta "Cuenta propia `fila1' \\" _n

file write tabla_cuenta "\bottomrule" _n
file write tabla_cuenta "\end{tabular}" _n
file write tabla_cuenta "\end{table}" _n

file close tabla_cuenta

restore


********************************************************************************
** GRÁFICO 1: Evolución temporal de la brecha salarial (1998-2021)
**            Indicador principal del paper
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(año p207)
reshape wide salario_hora, i(año) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

destring año, replace

twoway (connected brecha_pct año, lcolor(navy) mcolor(navy) msymbol(circle)), ///
       title("Brecha salarial de género en Perú (1998-2021)") ///
       subtitle("(1 - salario mujer / salario hombre) × 100") ///
       ytitle("Brecha (%)") xtitle("") ///
       ylabel(0(5)30, grid format(%9.0f)) ///
       xlabel(1998(2)2020, angle(45)) ///
       yline(0, lcolor(gs12) lpattern(dash)) ///
       legend(off) ///
       note("Fuente: ENAHO. Ocupados 15-65 años con ingreso positivo.") ///
       name(g1_brecha_temporal, replace)
	   
graph export "$graphs/g1_brecha_temporal.png", name(g1_brecha_temporal) replace
restore


********************************************************************************
** GRÁFICO 2: Salario promedio por hora, hombres vs mujeres
**            Permite ver si la brecha se cierra porque mujeres suben
**            o porque hombres bajan
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(año p207)
reshape wide salario_hora, i(año) j(p207)

destring año, replace

twoway (connected salario_hora1 año, lcolor(blue) mcolor(blue) msymbol(square) ///
            lwidth(medium)) ///
       (connected salario_hora2 año, lcolor(cranberry) mcolor(cranberry) ///
            msymbol(triangle) lwidth(medium)), ///
       title("Salario promedio por hora según sexo (1998-2021)") ///
       ytitle("Soles por hora") xtitle("") ///
       ylabel(, grid format(%9.1f)) ///
       xlabel(1998(2)2020, angle(45)) ///
       legend(order(1 "Hombres" 2 "Mujeres") pos(6) rows(1)) ///
       note("Fuente: ENAHO. Salario ponderado por factor de expansión.") ///
       name(g2_salarios_sexo, replace)
	   
graph export "$graphs/g2_salarios_sexo.png", name(g2_salarios_sexo) replace
restore


********************************************************************************
** GRÁFICO 3: Brecha salarial por zona (Urbana vs Rural)
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(año zona p207)
reshape wide salario_hora, i(año zona) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

destring año, replace

twoway (connected brecha_pct año if zona == 1, lcolor(blue) mcolor(blue) ///
            msymbol(square) lwidth(medium)) ///
       (connected brecha_pct año if zona == 0, lcolor(forest_green) ///
            mcolor(forest_green) msymbol(triangle) lwidth(medium)), ///
       title("Brecha salarial de género por zona (1998-2021)") ///
       ytitle("Brecha (%)") xtitle("") ///
       ylabel(, grid format(%9.0f)) ///
       xlabel(1998(2)2020, angle(45)) ///
       legend(order(1 "Urbana" 2 "Rural") pos(6) rows(1)) ///
       note("Fuente: ENAHO. Brecha = (1 - salario mujer/salario hombre) × 100.") ///
       name(g3_brecha_zona, replace)
	   
graph export "$graphs/g3_brecha_zona.png", name(g3_brecha_zona) replace
restore


********************************************************************************
** GRÁFICO 4: Brecha salarial por grupo de edad
**            Muestra cómo la brecha se amplía con la edad (consistente
**            con la teoría de interrupciones laborales por maternidad)
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(g_edad p207)
reshape wide salario_hora, i(g_edad) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

graph bar brecha_pct, over(g_edad) ///
    blabel(bar, format(%4.1f)) ///
    bar(1, color(navy)) ///
    title("Brecha salarial de género por grupo etario") ///
    subtitle("Promedio 1998-2021") ///
    ytitle("Brecha (%)") ///
    note("Fuente: ENAHO. Brecha = (1 - salario mujer/salario hombre) × 100.") ///
    name(g4_brecha_edad, replace)
	
graph export "$graphs/g4_brecha_edad.png", name(g4_brecha_edad) replace
restore


********************************************************************************
** GRÁFICO 5: Brecha salarial por nivel educativo
**            Permite observar si mayor educación reduce o amplía la brecha
********************************************************************************

preserve
drop if p301a == 99                      // Excluir "no especificado"
collapse (mean) salario_hora [pw=fac500a], by(p301a p207)
reshape wide salario_hora, i(p301a) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

graph bar brecha_pct, over(p301a) ///
    blabel(bar, format(%4.1f) size(vsmall)) ///
    bar(1, color(navy)) ///
    title("Brecha salarial de género por nivel educativo") ///
    subtitle("Promedio 1998-2021") ///
    ytitle("Brecha (%)") ///
    note("Fuente: ENAHO. Excluye 'no especificado'.") ///
    name(g5_brecha_educ, replace)

graph export "$graphs/g5_brecha_educ.png", name(g5_brecha_educ) replace
restore


********************************************************************************
** GRÁFICO 6: Brecha salarial por sector económico (CIIU 1 dígito)
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(ciiu_1d p207)
drop if ciiu_1d == .
reshape wide salario_hora, i(ciiu_1d) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

graph hbar brecha_pct, over(ciiu_1d, sort(brecha_pct) descending ///
    label(labsize(vsmall))) ///
    blabel(bar, format(%4.1f) size(vsmall)) ///
    bar(1, color(navy)) ///
    title("Brecha salarial de género por sector económico") ///
    subtitle("Promedio 1998-2021") ///
    ytitle("Brecha (%)") ///
    note("Fuente: ENAHO. Clasificación CIIU a 1 dígito.") ///
    name(g6_brecha_sector, replace)

graph export "$graphs/g6_brecha_sector.png", name(g6_brecha_sector) replace
restore


********************************************************************************
** GRÁFICO 7: Brecha salarial por ocupación
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(ocupacion p207)
drop if ocupacion == .
reshape wide salario_hora, i(ocupacion) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

graph hbar brecha_pct, over(ocupacion, sort(brecha_pct) descending ///
    label(labsize(vsmall))) ///
    blabel(bar, format(%4.1f) size(vsmall)) ///
    bar(1, color(navy)) ///
    title("Brecha salarial de género por tipo de ocupación") ///
    subtitle("Promedio 1998-2021") ///
    ytitle("Brecha (%)") ///
    note("Fuente: ENAHO. Clasificación CIUO agregada en 8 categorías.") ///
    name(g7_brecha_ocupacion, replace)

graph export "$graphs/g7_brecha_ocupacion.png", name(g7_brecha_ocupacion) replace
restore


********************************************************************************
** GRÁFICO 8: Brecha por formalidad (formal vs informal)
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(año ocupinf p207)
drop if ocupinf == .
reshape wide salario_hora, i(año ocupinf) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

destring año, replace

twoway (connected brecha_pct año if ocupinf == 2, lcolor(blue) mcolor(blue) ///
            msymbol(square) lwidth(medium)) ///
       (connected brecha_pct año if ocupinf == 1, lcolor(cranberry) ///
            mcolor(cranberry) msymbol(triangle) lwidth(medium)), ///
       title("Brecha salarial de género: formal vs informal (1998-2021)") ///
       ytitle("Brecha (%)") xtitle("") ///
       ylabel(, grid format(%9.0f)) ///
       xlabel(1998(2)2020, angle(45)) ///
       legend(order(1 "Formal" 2 "Informal") pos(6) rows(1)) ///
       note("Fuente: ENAHO. Formal = afiliado a pensiones (p558a);" ///
            "1998-1999 usa proxy por categoría ocupacional.") ///
       name(g8_brecha_formalidad, replace)

graph export "$graphs/g8_brecha_formalidad.png", name(g8_brecha_formalidad) replace
restore


********************************************************************************
** GRÁFICO 9: Distribución del log-salario por sexo (superpuesto)
**            Visualiza la diferencia en toda la distribución, no solo la media
********************************************************************************

twoway (kdensity ln_salario_hora if p207 == 1, lcolor(blue) lwidth(medium)) ///
       (kdensity ln_salario_hora if p207 == 2, lcolor(cranberry) lwidth(medium)), ///
       title("Distribución del log-salario por hora según sexo") ///
       xtitle("Log(salario por hora)") ytitle("Densidad") ///
       legend(order(1 "Hombres" 2 "Mujeres") pos(6) rows(1)) ///
       note("Fuente: ENAHO 1998-2021. Kernel Epanechnikov.") ///
       name(g9_densidad_sexo, replace)

graph export "$graphs/g9_densidad_sexo.png", name(g9_densidad_sexo) replace


********************************************************************************
** GRÁFICO 10: Brecha por estado civil (casado vs no casado)
**             Relevante porque el paper incluye casado como control
********************************************************************************

preserve
collapse (mean) salario_hora [pw=fac500a], by(año casado p207)
drop if casado == .
reshape wide salario_hora, i(año casado) j(p207)
gen brecha_pct = (1 - salario_hora2/salario_hora1) * 100

destring año, replace

twoway (connected brecha_pct año if casado == 1, lcolor(cranberry) ///
            mcolor(cranberry) msymbol(square) lwidth(medium)) ///
       (connected brecha_pct año if casado == 0, lcolor(blue) ///
            mcolor(blue) msymbol(triangle) lwidth(medium)), ///
       title("Brecha salarial de género: casados vs no casados") ///
       ytitle("Brecha (%)") xtitle("") ///
       ylabel(, grid format(%9.0f)) ///
       xlabel(1998(2)2020, angle(45)) ///
       legend(order(1 "Casado(a)" 2 "Otro estado civil") pos(6) rows(1)) ///
       note("Fuente: ENAHO 1998-2021.") ///
       name(g10_brecha_casado, replace)

graph export "$graphs/g10_brecha_casado.png", name(g10_brecha_casado) replace
restore
