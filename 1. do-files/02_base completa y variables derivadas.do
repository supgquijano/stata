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
			
  Descripción 02_base completa y variables complementarias: Este do-file es la continuación de 01_limpieza_merge armoniza y combina las bases del módulo 500 de la ENAHO para completar el período 1997-2021, estandariza nombres de variables entre años,
  incorpora variables de otros módulos y termina de construir indicadores y variables necesarias para
  replicar la descomposición de la brecha salarial de género del artículo.
  
  Fecha de última modificación: 26/02/2026
==============================================================================*/
/*==============================================================================
  18. CONSTRUIR INGRESO POR TRABAJO ANUAL (2004-2021)
==============================================================================*/

foreach y of numlist 2004/2022 {

    use "$clean\enaho01a-`y'-500.dta", clear

    capture drop ingtrabw

    egen ingtrabw = rowtotal(i524a1 d529t i530a d536 i538a1 d540t i541a d543 d544t)

    label var ingtrabw "Ingreso por trabajo anual `y'"

    save "$clean\enaho01a-`y'-500.dta", replace
}


/*==============================================================================
  19. ARMONIZAR VARIABLE AÑO EN BASE 2009 Y CREAMOS hay_menor6
  La base 2009 tiene "año" en lugar de "aÑo" (problema de encoding).
==============================================================================*/

use "$clean\enaho01a-2009-500.dta", clear	
capture rename año aÑo
save "$clean\enaho01a-2009-500.dta", replace 	
* Se crea hay_menor6
forvalues y = 2007/2022 {

    use "$clean\enaho01-`y'-200.dta", clear

    *-----------------------------------
    * Indicador persona: menor de 6 años
    *-----------------------------------
    capture drop menor6
	capture drop hay_menor6
    gen menor6 = p208a < 6 if p208a != .

    *-----------------------------------
    * Indicador hogar: existe al menos un menor de 6
    *-----------------------------------
    bysort conglome vivienda hogar: egen hay_menor6 = max(menor6)

    *-----------------------------------
    * (Opcional) etiquetas
    *-----------------------------------
    label define lbl_menor6 0 "No" 1 "Sí", replace
    label values hay_menor6 lbl_menor6

    *-----------------------------------
    * Guardar sobrescribiendo la base
    *-----------------------------------
    save "$clean\enaho01-`y'-200.dta", replace
}
 
 
**# se une las base 300 y 500 de ehano 2004-2022 (2022 es el año que le estamos añadiendo como parte del plan de extensión)

forvalues y = 2004/2022 {

    *-----------------------------------
    * Guardar copia temporal del módulo 300
    *-----------------------------------
    use "$clean\enaho01a-`y'-300.dta", clear
    
    duplicates drop conglome vivienda hogar codperso, force
    
    tempfile base300
    save `base300'

    *-----------------------------------
    * Abrir módulo 500 (master)
    *-----------------------------------
    use "$clean\enaho01a-`y'-500.dta", clear

    *-----------------------------------
    * Merge con módulo 300 (solo anios_educ)
    *-----------------------------------
    merge m:1 conglome vivienda hogar codperso ///
        using `base300', keepusing(anios_educ p301b)

    *-----------------------------------
    * Mantener solo los que están en ambas bases
    *-----------------------------------
    keep if _merge == 3
    drop _merge

    *-----------------------------------
    * Guardar base actualizada
    *-----------------------------------
    save "$clean\enaho01a-`y'-500.dta", replace
}
 
**# se une las base 200 y 500 de ehano 2004-2022 (2022 es el año que le estamos añadiendo como parte del plan de extensión)
 
forvalues y = 2007/2022 {

    *-----------------------------------
    * Guardar una copia temporal de la base 200
    *-----------------------------------
    use "$clean\enaho01-`y'-200.dta", clear
    duplicates drop conglome vivienda hogar, force
    tempfile base200
    save `base200'

    *-----------------------------------
    * Abrir módulo 500 (master)
    *-----------------------------------
    use "$clean\enaho01a-`y'-500.dta", clear

    *-----------------------------------
    * Merge con la base 200 (solo hay_menor6)
    *-----------------------------------
    merge m:1 conglome vivienda hogar using `base200', keepusing(hay_menor6)

    *-----------------------------------
    * Mantener solo casos que están en ambas bases
    *-----------------------------------
    keep if _merge == 3
    drop _merge

    *-----------------------------------
    * Guardar la base 500 actualizada
    *-----------------------------------
    save "$clean\enaho01a-`y'-500.dta", replace
}

 	
	
* se crea las variable perfectamente para todos los años , salvo 2004-2006 en el que hay menos observaciones para la var hay_menor6 porque no  coinciden a nivel de merge la base 500 y 200 para esos años solo sale merge para pocos valores

forvalues y = 2004/2006 {

    use "$clean\enaho01a-`y'-500.dta", clear
    capture drop hay_menor6
	gen hay_menor6 = .
    save "$clean\enaho01a-`y'-500.dta", replace
}

/*==============================================================================
  20. CREAR ARCHIVOS TEMPORALES Y COMBINAR BASES 2004-2022
==============================================================================*/

local años 2004/2022

* Inicializar con base del primer año
local y = 2004
use "$clean\enaho01a-`y'-500.dta", clear
keep estrato ubigeo p208a p207 p209 p301a p301b p505 p506  p513t p523 ocu500 ocupinf ingtrabw p524a1 p507 fac500a hay_menor6  aÑo
save "$clean\temp_`y'.dta", replace

* Loop para los años restantes
forvalues y = 2005/2022 {
    local base = "$clean\enaho01a-`y'-500.dta"
    
    use "`base'", clear
    keep estrato ubigeo p208a p207 p209 p301a p301b ocu500 p505 p506  p513t p523 ocupinf ingtrabw p524a1  p507 fac500a hay_menor6   aÑo
    save "$clean\temp_`y'.dta", replace
}

* Append de todas las bases 2004-2022
use "$clean\temp_2004.dta", clear
forvalues y = 2005/2022 {
    append using "$clean\temp_`y'.dta"
}

save "$clean\Enaho01A_500_2004_2022_subset.dta", replace

rename aÑo año                           // Estandarizar nombre
save "$clean\Enaho01A_500_2004_2022_subset.dta", replace


/*==============================================================================
  21. COMBINAR BASE COMPLETA 1997-2022
==============================================================================*/

* Convertir año a string en base 1997-2003 para compatibilidad con append
use "$clean\Enaho01A_500_1997_2003_subset.dta", clear
tostring año, replace format(%04.0f)
save "$clean\Enaho01A_500_1997_2003_subset.dta", replace

* Abrir 2004-2022 y agregar 1997-2003
use "$clean\Enaho01A_500_2004_2022_subset.dta", clear
append using "$clean\Enaho01A_500_1997_2003_subset.dta"

save "$clean\Enaho01A_500_1997_2022_subset.dta", replace

sort año	
save "$clean\Enaho01A_500_1997_2022_subset.dta", replace


/*==============================================================================
  22. CONSTRUCCIÓN DE VARIABLES DERIVADAS
  A partir de la base combinada 1997-2022 se construyen las variables
  requeridas por el modelo del artículo.
==============================================================================*/

* --- 22.1 Cuenta propia (desde categoría ocupacional p507) --- *
gen cuenta_propia = .

replace cuenta_propia = 1 if p507 == 1 | p507 == 2      // Empleador + independiente
replace cuenta_propia = 0 if inlist(p507, 3, 4, 5, 6, 7) // Resto

label define cuenta_lbl 0 "No cuenta propia" 1 "Cuenta propia"
label values cuenta_propia cuenta_lbl
tab cuenta_propia


* --- 22.2 Región / Departamento (desde ubigeo) --- *
destring ubigeo, replace
gen region = floor(ubigeo/10000)         // Primeros 2 dígitos = departamento

label define region_lbl ///
1 "Amazonas" 2 "Áncash" 3 "Apurímac" 4 "Arequipa" 5 "Ayacucho" ///
6 "Cajamarca" 7 "Callao" 8 "Cusco" 9 "Huancavelica" 10 "Huánuco" ///
11 "Ica" 12 "Junín" 13 "La Libertad" 14 "Lambayeque" 15 "Lima" ///
16 "Loreto" 17 "Madre de Dios" 18 "Moquegua" 19 "Pasco" 20 "Piura" ///
21 "Puno" 22 "San Martín" 23 "Tacna" 24 "Tumbes" 25 "Ucayali"
label values region region_lbl


* --- 22.3 Zona urbana/rural (desde estrato) --- *
gen zona = .

replace zona = 1 if inrange(estrato,1,6)     // Estratos 1-6 = urbano
replace zona = 0 if inlist(estrato,7,8)       // Estratos 7-8 = rural

label define zona_lbl 0 "Rural" 1 "Urbana", modify
label values zona zona_lbl

tab zona


* --- 22.4 Ocupación agregada (8 categorías, desde código CIUO p505) --- *
gen ocupacion = .

* 1. Profesional y técnico (códigos CIUO 211-396)
replace ocupacion = 1 if inrange(p505,211,219) | inrange(p505,221,229) ///
                         | inrange(p505,231,239) | inrange(p505,241,247) ///
                         | inrange(p505,251,259) | inrange(p505,271,283) ///
                         | inrange(p505,311,319) | inrange(p505,321,324) ///
                         | inrange(p505,331,335) | inrange(p505,341,356) ///
                         | inrange(p505,361,379) | inrange(p505,381,383) ///
                         | inrange(p505,391,396)

* 2. Director o funcionario superior (códigos CIUO 111-148)
replace ocupacion = 2 if inrange(p505,111,116) | inrange(p505,121,129) ///
                         | inrange(p505,131,139) | inrange(p505,141,148)

* 3. Administrativo y nivel intermedio (códigos CIUO 411-462)
replace ocupacion = 3 if inrange(p505,411,419) | inrange(p505,421,423) ///
                         | inrange(p505,431,436) | inrange(p505,441,444) ///
                         | inrange(p505,451,456) | inrange(p505,461,462)

* 4. Comerciantes y vendedores (códigos CIUO 511-931)
replace ocupacion = 4 if inrange(p505,511,512) | inrange(p505,521,528) ///
                         | inrange(p505,571,583) | inrange(p505,911,927) ///
                         | p505 == 931

* 5. En servicios (códigos CIUO 531-961)
replace ocupacion = 5 if inrange(p505,531,565) | inrange(p505,941,952) ///
                         | inrange(p505,953,961) 

* 6. Trabajadores agrícolas (códigos CIUO 611-973)
replace ocupacion = 6 if inrange(p505,611,617) | inrange(p505,621,625) ///
                         | inrange(p505,631,635) | inrange(p505,636,641) ///
                         | inrange(p505,971,973)

* 7. Obreros no agrícola, maquinaria y transporte (códigos CIUO 711-986)
replace ocupacion = 7 if inrange(p505,711,799) | inrange(p505,871,886) ///
                         | inrange(p505,981,986)

* 8. FFAA (Fuerzas Armadas) (códigos CIUO 11-24)
replace ocupacion = 8 if inrange(p505,11,15) | inrange(p505,21,24)

recast int ocupacion

label define ocup_label 1 "Profesional y técnico" ///
                        2 "Director o funcionario superior" ///
                        3 "Administrativo y nivel intermedio" ///
                        4 "Comerciantes y vendedores" ///
                        5 "En servicios" ///
                        6 "Trabajadores agrícolas" ///
                        7 "Obreros no agrícola, maquinaria y transporte" ///
                        8 "FFAA (Fuerzas Armadas)"

label values ocupacion ocup_label

* --- 22.5 Sector económico CIIU a 1 dígito (desde código CIIU p506) --- *
gen ciiu_1d = .

* 1. Agricultura, caza, silvicultura y pesca
replace ciiu_1d = 1 if inlist(p506, ///
111,112,113,121,122,130,140,150,200,500)

* 2. Explotación de minas y canteras
replace ciiu_1d = 2 if inlist(p506, ///
1010,1020,1030,1110,1120,1200,1310,1320,1410,1421,1422,1429)

* 3. Industria manufacturera
replace ciiu_1d = 3 if inlist(p506, ///
1511,1512,1513,1514,1515,1520,1531,1532,1533,1541,1542,1543,1544,1549,1551,1552,1553,1554,1600,1711,1712,1721,1722,1723,1729,1730,1810,1820,1911,1912,1920,2010,2021,2022,2023,2029,2101,2102,2109,2211,2212,2213,2219,2221,2222,2230,2310,2320,2330,2411,2412,2413,2421,2422,2423,2424,2429,2430,2511,2519,2520,2610,2691,2692,2693,2694,2695,2696,2699,2710,2720,2731,2732,2811,2812,2813,2891,2892,2893,2899,2911,2912,2913,2914,2915,2919,2921,2922,2923,2924,2925,2926,2927,2929,2930,3000,3110,3120,3130,3140,3150,3190,3210,3220,3230,3311,3312,3313,3320,3330,3410,3420,3430,3511,3512,3520,3530,3591,3592,3599,3610,3691,3692,3693,3694,3699,3710,3720)

* 4. Electricidad, gas y agua
replace ciiu_1d = 4 if inlist(p506, 4010,4020,4030,4100)

* 5. Construcción
replace ciiu_1d = 5 if inlist(p506,4510,4520,4530,4540,4550)

* 6. Comercio, restaurantes y hoteles
replace ciiu_1d = 6 if inlist(p506,5010,5020,5030,5040,5050,5110,5121,5122,5131,5139,5141,5142,5143,5149,5150,5190,5211,5219,5220,5231,5232,5233,5234,5239,5240,5251,5252,5259,5260,5270,5510,5520)

* 7. Transporte y almacenamiento
replace ciiu_1d = 7 if inlist(p506,6010,6021,6022,6023,6030,6110,6120,6210,6220,6301,6302,6303,6304,6309,6411,6412,6420)

* 8. Establecimientos financieros, seguros e inmuebles
replace ciiu_1d = 8 if inlist(p506,6511,6519,6591,6592,6599,6601,6602,6603,6711,6712,6719,6720,7010,7020,7111,7112,7113,7121,7122,7123,7129,7130,7210,7220,7230,7240,7250,7290,7310,7320,7411,7412,7413,7414,7421,7422,7430,7491,7492,7493,7494,7495,7499,7511,7512,7513,7514,7521,7522,7523,7530)

* 9. Servicios sociales y comunales
replace ciiu_1d = 9 if inlist(p506,8010,8021,8022,8030,8090,8511,8512,8519,8520,8531,8532,9000,9111,9112,9120,9191,9192,9199,9211,9212,9213,9214,9219,9220,9231,9232,9233,9241,9249,9301,9302,9303,9309,9500,9900)

label define ciiu_1d 1 "Agricultura, caza, silvicultura y pesca" ///
                     2 "Explotación de minas y canteras" ///
                     3 "Industria manufacturera" ///
                     4 "Electricidad, gas y agua" ///
                     5 "Construcción" ///
                     6 "Comercio, restaurantes y hoteles" ///
                     7 "Transporte y almacenamiento" ///
                     8 "Establecimientos financieros, seguros e inmuebles" ///
                     9 "Servicios sociales y comunales"

label values ciiu_1d ciiu_1d

tab ciiu_1d


* --- 22.6 Dummy de casado (desde estado civil p209) --- *
gen casado = .

replace casado = 1 if p209 == 2                     // Casado(a)
replace casado = 0 if inlist(p209, 1, 3, 4, 5, 6)   // Soltero, conviviente, etc.

replace casado = . if p209 == 9                      // No especificado → missing

label define casado_lbl 0 "Otro" 1 "Casado(a)", modify
label values casado casado_lbl

tab casado

* --- 22.7 anios_educ (desde p301a y p301b) --- *
**# creamos la variable anios_educ

label define p301a 12 "Básica especial", modify

/*
Categoría	Años asignados
Sin nivel	0
Inicial	0
Primaria incompleta	3 (promedio)
Primaria completa	6
Secundaria incompleta	8.5 (promedio)
Secundaria completa	11
Sup. no univ. incompleta	13
Sup. no univ. completa	14
Univ. incompleta	14
Univ. completa	16
Maestría/Doctorado	18
Básica especial	6 (criterio conservador)
*/

 * Crear variable de años de educación
capture drop anios_educ
gen anios_educ = .

* Sin nivel / Inicial
replace anios_educ = 0 if inlist(p301a,1,2)

* Primaria
replace anios_educ = p301b if p301a==3       // incompleta
replace anios_educ = 6 if p301a==4           // completa

* Secundaria
replace anios_educ = 6 + p301b if p301a==5   // incompleta
replace anios_educ = 11 if p301a==6          // completa

* Superior no universitaria
replace anios_educ = 11 + p301b if p301a==7  // incompleta
replace anios_educ = 14 if p301a==8          // completa

* Universitaria
replace anios_educ = 11 + p301b if p301a==9  // incompleta
replace anios_educ = 16 if p301a==10         // completa

* Postgrado
replace anios_educ = 16 + p301b if p301a==11 // maestría/doctorado

* Básica especial
replace anios_educ = 6 if p301a==12

* Etiqueta descriptiva
label var anios_educ "años de educación "
save "$clean\Enaho01A_500_1997_2022_subset.dta", replace

/*==============================================================================
  23. FILTROS Y VARIABLES FINALES
==============================================================================*/

* --- 23.1 Restringir muestra a población en edad de trabajar (15-65 años) --- *
keep if p208a >= 15 & p208a <= 65

* --- 23.2 Tabla de verificación: sexo por año --- *
tab p207 año
save "$clean\Enaho01A_500_1997_2022_subset.dta", replace

* --- 23.3 Grupos de edad (5 categorías, siguiendo el paper) --- *
gen g_edad = .

replace g_edad = 1 if p208a >= 15 & p208a <= 25     // Jóvenes
replace g_edad = 2 if p208a >= 26 & p208a <= 35     // Adultos jóvenes
replace g_edad = 3 if p208a >= 36 & p208a <= 45     // Adultos
replace g_edad = 4 if p208a >= 46 & p208a <= 55     // Adultos mayores
replace g_edad = 5 if p208a >= 56 & p208a <= 65     // Pre-jubilación

label define edad_grupo 1 "15-25" 2 "26-35" 3 "36-45" 4 "46-55" 5 "56-65"
label values g_edad edad_grupo

* --- 23.4 Limpiar valor anómalo en variable sexo --- *
drop if p207 == -126                     // 1 observación con código inválido

*-----------------------------------
* Ingreso mensual
*-----------------------------------
gen ingtra_n = ingtrabw/12
label var ingtra_n "Ingreso por trabajo mensual"

*-----------------------------------
* Filtros
*-----------------------------------
keep if ocu500 == 1 & ingtra_n > 0
keep if p513t != .
keep if p513t != 0

*-----------------------------------
* Salario por hora
*-----------------------------------
gen salario_hora = ingtra_n /(p513t*4.3)
label var salario_hora "Salario por hora"

*-----------------------------------
* Logaritmos
*-----------------------------------
gen ln_ingtra_n   = ln(ingtra_n)
label var ln_ingtra_n "Logaritmo del ingreso mensual"

gen ln_salario_hora = ln(salario_hora)
label var ln_salario_hora "Logaritmo del salario por hora"

*-----------------------------------
* Años de experiencia potencial
*-----------------------------------
*podemos corregir restando 6 de edad de inicio sugerencia por valores altos de exp 
capture generate exp = p208a - anios_educ - 6
replace exp = 0 if exp < 0

*----------
* Formal 
*----------
gen formal = (ocupinf == 2)
label define formal_lbl 0 "Informal" 1 "Formal"
label values formal formal_lbl

* creamos exp2 
gen exp2 = exp^2
* generamos mujer para aplicar oaxaca blinder 
gen mujer = (p207==2)
gen hombre = (p207==1)
capture drop gaedu* gedad* rama* ocu* reg*

* Grupo etario
tab g_edad, gen(gedad)

* Rama económica
tab ciiu_1d, gen(rama)

* Ocupación
tab ocupacion, gen(ocu)
*Año es string, convertir a numérico
destring año, replace

* Región
tab region, gen(reg)

* guardamos la base modificada 
save "$clean\Enaho01A_500_1997_2022_subset.dta", replace


