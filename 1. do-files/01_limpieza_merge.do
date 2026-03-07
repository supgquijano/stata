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
			
  Descripción 01_limpieza_merge: Este do-file armoniza y combina las bases del módulo 500 de la 
  ENAHO para el período 1997-2003, estandariza nombres de variables entre años,
  incorpora variables de otros módulos para
  replicar la descomposición de la brecha salarial de género del artículo.
  
  Fecha de última modificación: 26/02/2026
==============================================================================*/

/*------------------------------------------------------------------------------
  DICCIONARIO DE VARIABLES
  
  A. Variables extraídas directamente de la ENAHO (nombre estandarizado):
  ---------------------------------------------------------------------------
  Variable   | Descripción                          | Módulo | Tipo
  -----------|--------------------------------------|--------|---------------
  p207       | Sexo (1=Hombre, 2=Mujer)             | 200    | Categórica
  p208a      | Edad en años cumplidos               | 200    | Continua
  p209       | Estado civil                         | 200    | Categórica
  p301a      | Nivel educativo alcanzado            | 300    | Categórica
  p505       | Ocupación principal (código CIUO)    | 500    | Categórica
  p506       | Actividad económica (código CIIU)    | 500    | Categórica
  p507       | Categoría ocupacional                | 500    | Categórica
  p513t      | Horas trabajadas (semana)            | 500    | Continua
  p523       | Período de pago                      | 500    | Categórica
  p524a1     | Ingreso monetario actividad ppal.    | 500    | Continua
  p558a      | Afiliación a pensiones (formalidad)  | 500    | Categórica
  ocu500     | Condición de ocupación               | 500    | Categórica
  ocupinf    | Ocupación informal (1=Inf, 2=Formal) | 500    | Categórica
  fac500a    | Factor de expansión (ponderador)     | 500    | Continua
  estrato    | Estrato (1-6=Urbano, 7-8=Rural)      | 100    | Categórica
  ubigeo     | Código de ubicación geográfica       | 100    | String/Num
  
  B. Variables construidas en este do-file:
  ---------------------------------------------------------------------------
  Variable       | Descripción                      | Construcción
  ---------------|----------------------------------|-------------------------
  año            | Año de la encuesta               | Generada para 1997-2003
  ingtrabw       | Ingreso por trabajo anual        | Suma de componentes
  cuenta_propia  | Dummy cuenta propia (0/1)        | Desde p507
  region         | Departamento (1-25)              | Primeros 2 dígitos ubigeo
  zona           | Urbano/Rural (0=Rural, 1=Urbana) | Desde estrato
  ocupacion      | Ocupación agregada (8 categorías)| Desde p505 (código CIUO)
  ciiu_1d        | Sector económico (9 categorías)  | Desde p506 (código CIIU)
  casado         | Dummy casado (0/1)               | Desde p209
  g_edad         | Grupo etario (5 categorías)      | Desde p208a
  hay_menor6     | Dummy hijos menore a 6 años (0/1)| Desde p208a del módulo 200
  ln_salario_hora| Logaritmo del salario por hora   | Desde ingtrabw
  
  C. Armonización de nombres entre años (ENAHO cambió nombres):
  ---------------------------------------------------------------------------
  Año(s)     | Nombre original    | Nombre estandarizado
  -----------|--------------------|---------------------
  1997       | EDADEM             | p208a
  1997       | SEXOEM             | p207
  1997       | ESTCIVEM           | p209
  1997       | OCPRINCI           | p505
  1997       | OCPCIIUU           | p506
  1997       | OCSCATEG           | p507
  1997       | OCPHORTO           | p513t
  1997       | INDPAGO            | p523
  1997       | INGBRUHD           | p524a1
  1997       | FACTOREM           | fac500a
  1997       | OCUPAEM            | ocu500
  1998-1999  | FAC_EMPL           | fac500a
  1998-1999  | OCUPA              | ocu500
  1999       | P303A              | p301a
  2000       | SEX500             | p207
  2000       | EDA500             | p208a
  2000       | EDU500             | p301a
  2000       | CIV500             | p209
  2000-2003  | FAC500             | fac500a
  2003       | P5041              | p5151
  1997       | NIVEDUCA           | p301a (desde módulo 300)
  ---------------------------------------------------------------------------
  
  Nota: Para 1997-1998, la variable p558a (afiliación a pensiones) no existe
  en los microdatos originales. Como proxy se utilizó la categoría ocupacional
  (p507), clasificando como informales a TFNR, trabajadores del hogar y otros
  (p507 = 5, 6, 7) y como formales al resto (p507 = 1, 2, 3, 4).
------------------------------------------------------------------------------*/


/*==============================================================================
  0. CONFIGURACIÓN INICIAL
==============================================================================*/


* --- Rutas relativas: el usuario solo debe modificar esta línea --- *
* INSTRUCCIÓN: Cambiar la ruta de abajo a la carpeta raíz del proyecto
gl cwd 			"C:\Users\abbye\OneDrive\Documentos\TRABAJO LAB STATA" 

	global raw  	 "$cwd/2. datos/1. raw"
	global modif     "$cwd/2. datos/2. modificado"
	global clean 	 "$cwd/2. datos/3. clean"
	global graphs 	 "$cwd/3. graficas"
	global tables 	 "$cwd/4. tablas"
	global logs 	 "$cwd/5. log"


/*==============================================================================
  1. RECODIFICACIÓN UNICODE DE BASES 2004-2021
  Las bases .dta de estos años requieren retraducción a UTF-8.
==============================================================================*/
	
unicode encoding set latin1

forvalues y = 2004/2021 {
    local base = "enaho01a-`y'-500.dta"

    capture confirm file "`base'"        // Verifica si el archivo existe
    if _rc continue

    unicode retranslate "`base'", transutf8

    display as text "Base `y' re-traducida a UTF-8"
}

	
/*==============================================================================
  2. IMPORTAR BASES 1997-2003 (formato SPSS → Stata)
  Los archivos .sav fueron renombrados manualmente para facilitar el loop.
==============================================================================*/

foreach yr in 1997 1998 1999 2000 2001 2002 2003 {

    import spss using "$clean/Enaho01A_500_`yr'.sav", clear case(lower)
    save "$clean/Enaho01a_500_`yr'.dta", replace
}

* Importamos las bases modulo 200 ( hogares)
forvalues y = 1997/2003 {

    import spss using "$clean\Enaho01-`y'IV-200.sav", clear

    save "$clean\Enaho01_200_`y'.dta", replace

/*==============================================================================
  3. CREAR VARIABLE AÑO PARA BASES 1997-2003
  Estas bases no traen año como variable; se genera manualmente.
==============================================================================*/

local path "$clean"

forvalues y = 1997/2003 {
    
    use "`path'/Enaho01A_500_`y'.dta", clear
    capture drop año
    gen año = `y'
    
    save "`path'/Enaho01A_500_`y'.dta", replace
}


}

/*==============================================================================
  3.1 INCORPORAMOS EL MÓDULO 300
  Este módulo nos servirá para recoger algunas de las variables necesarias para el análisis
==============================================================================*/
foreach yr in  1997 1998 1999 2000 2001 2002 2003 {

    import spss using "$clean/Enaho01A-`yr'IV-300.sav", clear case(lower)
    save "$clean/Enaho01A_300_`yr'.dta", replace
}

* renombramos ANOAPROB por p301b para hacer el merge entre bases
 use "$clean\Enaho01A_300_1997.dta", clear
capture rename anoaprob p301b
capture rename p300n  codperso
capture rename  viv vivienda
capture rename  hog hogar
capture rename  con conglome
capture rename niveduca p301a 
save "$clean\Enaho01A_300_1997.dta", replace
 
* Seguimos renombrando las variables para hacer merge entre el mòdulo 300 y el 500
use "$clean\enaho01A_500_1997.dta", clear
capture rename  viv vivienda
capture rename  hog hogar
capture rename  con conglome 
capture rename  codpers2 codperso 
save "$clean\enaho01A_500_1997.dta", replace  
 
 * Para la enaho 300 tiene solo 2,279  obs merge y para 1999-2000 tiene 11,452 obs  
forvalues y = 1997/2003 {
    *-----------------------------------
    * Guardar copia temporal del módulo 300
    *-----------------------------------
    use "$clean/Enaho01A_300_`y'.dta", clear
    duplicates drop conglome vivienda hogar codperso, force
    
    tempfile base300
    save `base300'

    *-----------------------------------
    * Abrir módulo 500 (master)
    *-----------------------------------
    use "$clean\Enaho01A_500_`y'.dta", clear

    *-----------------------------------
    * Merge con módulo 300 (solo anios_educ)
    *-----------------------------------
    merge m:1 conglome vivienda hogar codperso   ///
        using `base300', keepusing(p301a p301b)

    *-----------------------------------
    * Mantener solo los que están en ambas bases
    *-----------------------------------
    keep if _merge == 3
    drop _merge

    *-----------------------------------
    * Guardar base actualizada
    *-----------------------------------
    save "$clean\enaho01A_500_`y'.dta", replace
}	


/*==============================================================================
  4. INCORPORAR VARIABLES DE OTROS MÓDULOS PARA 2001
  La base 2001 del módulo 500 no contiene p207, p208a, p209 ni p301a.
  Se traen del módulo 200 (características del hogar) y 300 (educación).
==============================================================================*/

* --- 4.1 Importar módulos 200 y 300 de 2001 --- *
import spss "$clean\Enaho01-2001IV-200.sav", clear
save "$clean\Enaho01_200_2001.dta", replace
import spss using "$clean\Enaho01A-2001IV-300.sav", clear
save "$clean\Enaho01A_2001IV_300.dta", replace

* --- 4.2 Estandarizar nombres en módulo 200 --- *
use "$clean\Enaho01_200_2001.dta" , clear
capture rename  VIV vivienda
capture rename  HOG hogar
capture rename  CON conglome  
capture rename  EDAD p208a
save "$clean\Enaho01_200_2001.dta", replace

*1998-2003 rename variables vivienda hogar conglome
forvalues y = 1998/2003 {

    use "$clean\Enaho01_200_`y'.dta", clear

    capture rename VIVIENDA vivienda
    capture rename HOGAR  hogar
    capture rename CONGLOME conglome

    save "$clean\Enaho01_200_`y'.dta", replace
}

* renombras las variables para homogenizar 
forvalues y = 1998/2003 {

    use "$clean\Enaho01_200_`y'.dta", clear

    * Renombrar edad a p208a según año
    if inlist(`y', 1998, 1999, 2000) {
        capture rename P208A p208a
    }
    else if inlist(`y', 2001, 2002) {
        capture rename p208a p208a
    }
    else if `y' == 2003 {
        capture rename P208A p208a
    }

    save "$clean\Enaho01_200_`y'.dta", replace
}

**# renombramos variables para Enaho modulo 200 1997
use "$clean\Enaho01_200_1997.dta" , clear
capture rename  VIV vivienda
capture rename  HOG hogar
capture rename  CON conglome  
capture rename  EDAD p208a
save "$clean\Enaho01_200_1997.dta" , replace

**# Además; creamos la variable niños menores de 6 años 
forvalues y = 1997/2003 {

    use "$clean\Enaho01_200_`y'.dta", clear

    * Indicador persona: menor de 6 años
	capture drop menor6
	capture drop hay_menor6
    gen menor6 = p208a < 6 if p208a != .

    * Indicador hogar: existe al menos un menor de 6
    bysort conglome vivienda hogar: egen hay_menor6 = max(menor6)

    * etiquetas
    label define lbl_menor6 0 "No" 1 "Sí", replace
    label values hay_menor6 lbl_menor6

    save "$clean\Enaho01_200_`y'.dta", replace
}

* Seguimos renombrando las variables para hacer merge entre el mòdulo 200 y el 500
use "$clean\enaho01A_500_1997.dta", clear
capture rename  viv vivienda
capture rename  hog hogar
capture rename  con conglome 
capture rename  codpers2 codperso 
save "$clean\enaho01A_500_1997.dta", replace 


forvalues y = 1997/2003 {

    use "$clean\Enaho01_200_`y'.dta", clear

    *-----------------------------------
    * Renombrar CODPERSO a codperso solo si existe
    *-----------------------------------
    capture rename CODPERSO codperso

    save "$clean\Enaho01_200_`y'.dta", replace
}
* finalmente hacemos merge entre la base 200 y 500 
forvalues y = 1997/2003 {

    *-----------------------------------
    * Abrir módulo 500 (master)
    *-----------------------------------
    use "$clean\enaho01A_500_`y'.dta", clear

    *-----------------------------------
    * Merge 1:1 con módulo 200
    *-----------------------------------
    merge 1:1 conglome vivienda hogar codperso ///
        using "$clean\Enaho01_200_`y'.dta", ///
        keepusing(hay_menor6)

    *-----------------------------------
    * Mantener solo matches
    *-----------------------------------
    keep if _merge == 3
    drop _merge

    *-----------------------------------
    * Guardar
    *-----------------------------------
    save "$clean\enaho01A_500_`y'.dta", replace
}

* --- 4.3 Merge: traer sexo, edad y estado civil desde módulo 200 --- *
use "$clean\enaho01A_500_2001.dta", clear
merge 1:1 conglome vivienda hogar codpers ///
    using "$clean\Enaho01_200_2001.dta", ///
    keepusing(p207 p208a p209)
keep if _merge == 3                      // Solo observaciones con match
drop _merge

label variable p207 "sexo"
label define sexo 1 "Hombre" 2 "Mujer", replace
label values p207 sexo
save "$clean\Enaho01A_500_2001.dta", replace

* --- 4.4 Merge: traer educación desde módulo 300 --- *
use "$clean\Enaho01A_2001IV_300.dta", clear
capture rename CONGLOME conglome
save "$clean\Enaho01A_2001IV_300.dta", replace

use "$clean\enaho01A_500_2001.dta", clear
merge 1:1 conglome vivienda hogar codpers ///
    using "$clean\Enaho01A_2001IV_300.dta", ///
    keepusing(p301a p301b)
keep if _merge == 3
drop _merge
save "$clean\Enaho01A_500_2001.dta", replace


/*==============================================================================
  5. ARMONIZAR NOMBRES DE VARIABLES ENTRE AÑOS (2000, 2003, 1999)
  Cada año de la ENAHO usó nombres distintos para las mismas variables.
==============================================================================*/

* --- 5.1 Base 2000: renombrar variables con sufijo propio --- *
use "$clean\Enaho01A_500_2000.dta", clear
capture rename sex500 p207                // Sexo
capture rename eda500 p208a              // Edad
capture rename edu500 p301a              // Educación
capture rename civ500 p209               // Estado civil
save "$clean\Enaho01A_500_2000.dta", replace

* --- 5.2 Base 2003: renombrar variable de negocio propio --- *
use "$clean\Enaho01A_500_2003.dta", clear
capture rename p5041 p5151
save "$clean\Enaho01A_500_2003.dta", replace 

* --- 5.3 Base 1999: renombrar variable de educación --- *
use "$clean\Enaho01A_500_1999.dta", clear
capture rename p303a p301a               // Educación en 1999 se llama p303a
save "$clean\Enaho01A_500_1999.dta", replace 


/*==============================================================================
  6. IMPORTAR MÓDULOS AUXILIARES PARA 1997
  La base 1997 tiene estructura muy distinta. Se importan: Sumaria (ingresos),
  módulo 100 (vivienda: ubigeo, estrato) y módulo 300 (educación).
==============================================================================*/

* --- 6.1 Sumaria 1997: ingresos del hogar --- *
import spss using "$clean\Sumaria1997-IV.sav", clear
capture rename  VIV vivienda
capture rename  HOG hogar
capture rename  CON conglome  
save "$clean\Sumaria_1997_IV.dta", replace

* --- 6.2 Módulo 300 de 1997: educación --- *
import spss using "$clean/Enaho01A_300_1997.sav", clear
capture rename  VIV vivienda
capture rename  HOG hogar
capture rename  CON conglome
capture rename NIVEDUCA p301a            // Nivel educativo
capture rename ANOAPROB p301b
save "$clean/Enaho01A_300_1997.dta", replace 

* --- 6.3 Módulo 100 de 1997: vivienda (ubigeo, estrato) --- *
import spss using "$clean/Enaho01A-1997IV-100.sav", clear
save "$clean/Enaho01A_1997IV_100.dta", replace
capture rename  VIV vivienda
capture rename  HOG hogar
capture rename  CON conglome
save "$clean/Enaho01A_1997IV_100.dta", replace


/*==============================================================================
  7. ARMONIZAR FACTORES DE EXPANSIÓN
  Cada período usa un nombre distinto para el ponderador muestral.
==============================================================================*/

* --- 7.1 Factor 1997: factorem → fac500a --- *
use "$clean\enaho01A_500_1997.dta", clear
capture rename factorem fac500a
save "$clean\enaho01A_500_1997.dta", replace

* --- 7.2 Factor 1998-1999: fac_empl → fac500a --- *
use "$clean\enaho01A_500_1998.dta", clear
capture rename fac_empl fac500a
save "$clean\enaho01A_500_1998.dta", replace

use "$clean\enaho01A_500_1999.dta", clear
capture rename fac_empl fac500a
save "$clean\enaho01A_500_1999.dta", replace


/*==============================================================================
  8. COMBINAR MÓDULOS PARA BASE 1997
  Se unen: módulo 500 + Sumaria + módulo 100 + módulo 300 mediante joinby.
  Nota: joinby realiza producto cartesiano; se desduplicará después.
==============================================================================*/

* --- 8.1 Unir con Sumaria (ingresos del hogar) --- *
use "$clean/Sumaria_1997_IV.dta", clear
keep vivienda hogar conglome INGBRUHD INGHOG1D INGSECHD INGEXTHD
tempfile sumaria
save `sumaria'

use "$clean/Enaho01A_500_1997.dta", clear
joinby vivienda hogar conglome using `sumaria'
save "$clean/Enaho01A_500_1997.dta", replace

* --- 8.2 Unir con módulo 100 (ubigeo, estrato) --- *
use "$clean/Enaho01A_1997IV_100.dta", clear
keep vivienda hogar conglome UBI ESTRATO
tempfile base100
save `base100'

use "$clean/Enaho01A_500_1997.dta", clear
joinby vivienda hogar conglome  using `base100'
save "$clean/Enaho01A_500_1997.dta", replace

* --- 8.3 Unir con módulo 300 (educación) --- *
use "$clean/Enaho01A_300_1997.dta", clear
keep vivienda hogar conglome p301a p301b
tempfile base300
save `base300'

use "$clean/Enaho01A_500_1997.dta", clear
joinby vivienda hogar conglome using `base300'
save "$clean/Enaho01A_500_1997.dta", replace


/*==============================================================================
  9. RENOMBRAR Y ESTANDARIZAR VARIABLES DE 1997
  La ENAHO 1997 usa nomenclatura completamente distinta a los años siguientes.
==============================================================================*/

use "$clean/Enaho01A_500_1997.dta", clear
capture rename ESTRATO estrato           // Estrato socioeconómico
capture rename UBI ubigeo                // Código de ubicación geográfica
capture  rename edadem p208a             // Edad
capture rename sexoem  p207              // Sexo
capture rename estcivem p209             // Estado civil
capture rename NIVEDUCA p301a            // Nivel educativo
capture rename ANOAPROB p301b			// Último año de estudios que aprobó
capture rename ocprinci p505             // Ocupación principal (CIUO)
capture rename ocpciiuu p506             // Actividad económica (CIIU)
capture rename ocscateg p507             // Categoría ocupacional
capture rename ocphorto  p513t           // Horas trabajadas
capture rename indpago p523              // Período de pago
capture rename INGBRUHD p524a1           // Ingreso bruto actividad principal

save "$clean/Enaho01A_500_1997.dta", replace

* --- 9.1 Desduplicar base 1997 (artefacto de los joinby) --- *
egen codpers = group(vivienda hogar codperso)
capture drop dup
duplicates tag codpers, gen(dup)
bysort codpers: keep if _n == 1
drop codpers
save "$clean/Enaho01A_500_1997.dta", replace


/*==============================================================================
  10. CONSTRUIR PROXY DE FORMALIDAD PARA 1997-1998
  La variable p558a (afiliación a pensiones) no existe en estos años.
  Se usa p507 (categoría ocupacional) como proxy:
    Informal (1): TFNR, trabajador del hogar, otro (p507 = 5, 6, 7)
    Formal   (2): Empleador, independiente, empleado, obrero (p507 = 1-4)
==============================================================================*/

forvalues y = 1997/1998 {
    use "$clean/Enaho01A_500_`y'.dta", clear

    gen p558a = .
    replace p558a = 1 if inlist(p507, 5, 6, 7)    // Informal
    replace p558a = 2 if inlist(p507, 1, 2, 3, 4) // Formal

    label define p558a_lbl 0 "Formal" 1 "Informal", replace
    label values p558a p558a_lbl
*/
    save "$clean/Enaho01A_500_`y'.dta", replace
}
    save "$clean/Enaho01A_500_`y'.dta", replace
	

/*==============================================================================
  11. ETIQUETAR VARIABLE p558a PARA 1999-2003
  Estas bases ya contienen p558a; solo se asignan labels.
==============================================================================*/

forvalues y = 1999/2003 {
    use "$clean/Enaho01A_500_`y'.dta", clear
      * 1. Definir los nuevos labels
     label define pensiones 1 "informal" 2 "formal"

* 2. Asignar los labels a la variable
     label values p558a pensiones
*/
    save "$clean/Enaho01A_500_`y'.dta", replace
}
    save "$clean/Enaho01A_500_`y'.dta", replace	
	

/*==============================================================================
  12. ESTANDARIZAR TIPOS Y FORMATOS (1997-2000)
  Asegura compatibilidad de variables para el append posterior.
==============================================================================*/

local años 1997 1998 1999 2000
foreach y of local años {
    display "Procesando año `y'..."

    use "$clean\Enaho01A_500_`y'.dta", clear
	
	capture confirm string variable p301b	
	//Estandarizar p301b para que en todas las bases sea byte
		if _rc == 0 {
        destring p301b, replace
    }
	
    tostring ubigeo, replace format(%06.0f)  // Preservar ceros a la izquierda
    recast int p524a1                        // Compatibilizar tipo numérico

    des estrato ubigeo p208a p207 p301a p301b p505 p506 p507 p513t p523  p524a1 año

    save "$clean\Enaho01A_500_`y'.dta", replace
}


/*==============================================================================
  13. ARMONIZAR FACTOR DE EXPANSIÓN PARA 2000-2003
  En estos años el ponderador se llama fac500 (no fac500a).
==============================================================================*/

forvalues y = 2000/2003 {
    use "$clean\enaho01A_500_`y'.dta", clear
    capture rename fac500 fac500a
    save "$clean\enaho01A_500_`y'.dta", replace
}


/*==============================================================================
  14. CONSTRUIR INGRESO POR TRABAJO ANUAL (1998-2003)
  *Se genera sumando todos los componentes de ingreso laboral.
==============================================================================*/

foreach y of numlist 1998/2003 {

    use "$clean/Enaho01A_500_`y'.dta", clear

    capture drop ingtrabw

    * Suma de componentes: principal + secundario + extras
    egen ingtrabw = rowtotal(i524a1 d529t i530a d536 i538a1 d540t i541a d543 d544t)

    label var ingtrabw "Ingreso por trabajo anual `y'"

    save "$clean/Enaho01A_500_`y'.dta", replace
	}

	
/*==============================================================================
  15. INGRESO POR TRABAJO ANUAL PARA 1997
  Las variables de ingreso en 1997 tienen nombres distintos.
  Equivalencias:
    INGHOG1D ≈ i524a1    TOTPAGES ≈ d529t    INGLIQUI ≈ i541a
    INGAUTOC ≈ d536      INGSECDE ≈ i538a1   INGEXTHD ≈ d544t
==============================================================================*/

/*
estas variables son similares a las de los años siguientes
INGHOG1D    i524a1
TOTPAGES  d529t
INGLIQUI   i541a
INGAUTOC  d536
INGSECDE   i538a1
INGSECHD   i538a1
INGEXTHD   d544t 
*/	

*
use "$clean\enaho01A_500_1997.dta", clear
capture rename ocupaem ocu500            // Condición de ocupación
save "$clean\enaho01A_500_1997.dta", replace


/*==============================================================================
  16. ARMONIZAR VARIABLE ocu500 PARA 1998-1999
  En estos años la variable se llama "ocupa".
==============================================================================*/

foreach y in 1998 1999 {

    use "$clean/enaho01A_500_`y'.dta", clear

    capture rename ocupa ocu500

    save "$clean/enaho01A_500_`y'.dta", replace
}

* --- Construir ingreso anual para 1997 --- *
use "$clean/Enaho01A_500_1997.dta", clear
egen ingtrabw = rowtotal(INGHOG1D totpages ingliqui ingautoc ingsecde INGSECHD INGEXTHD)

label var ingtrabw "Ingreso por trabajo anual 1997"

save "$clean/Enaho01A_500_1997.dta", replace


/*==============================================================================
  17. CREAR ARCHIVOS TEMPORALES Y COMBINAR BASES 1997-2003
  Se retienen solo las variables necesarias para el análisis.
==============================================================================*/

forvalues y = 1997/2003 {
    use "$clean\Enaho01A_500_`y'.dta", clear
    keep estrato ubigeo p208a p207 p301a p301b ocu500 p505 p506 p507 ingtrabw fac500a p513t p523 p558a p524a1 p209 hay_menor6 año
    save "$clean\temp`y'.dta", replace
}

* Append secuencial comenzando por 2002
use "$clean\temp2002.dta", clear
forvalues y = 2003(-1)1997 {
    if `y' != 2002 {
        append using "$clean\temp`y'.dta"
    }
}

rename p558a ocupinf                     // Renombrar para consistencia con 2004+
save "$clean/Enaho01A_500_1997_2003_subset.dta", replace

