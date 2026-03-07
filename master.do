/*
PROYECTO DE REPLICACIÓN: Brecha de género en los ingresos laborales en Perú
  Artículo: "Brecha de género en los ingresos laborales en Perú: un análisis 
            de su evolución en el periodo 1997-2021"
  Autores:  Urquidi, Chalup y Serrate (IDB-TN-2808, noviembre 2023)
  
  Curso:    Laboratorio de Econometría - STATA (Semestre 2026-0)
  Profesora: Sharon Espinoza

GRUPO B
*/  

cls
clear all
macro drop off
set more off
capture log close

* --- Rutas relativas: el usuario solo debe modificar esta línea --- *
* INSTRUCCIÓN: Cambiar la ruta de abajo a la carpeta raíz del proyecto
gl cwd 			"C:\Users\abbye\OneDrive\Documentos\TRABAJO LAB STATA" 

	global code		"$cwd/1. do-files"
	global raw  	 "$cwd/2. datos/1. raw"
	global modif     "$cwd/2. datos/2. modificado"
	global clean 	 "$cwd/2. datos/3. clean"
	global graphs 	 "$cwd/3. graficas"
	global tables 	 "$cwd/4. tablas"
	global logs 	 "$cwd/5. log"
	global output 	 "$cwd/6. resultados"


* --- Iniciar log ---
log using "$logs/entrega_final_grupob.smcl", replace	
 
* --- Ejecución de Do-files en orden secuencial --- *

* Paso 1: Limpieza y unión de módulos (ENAHO)
do "$code/01_limpieza_merge.do"

* Paso 2: Creación de la base final y variables (Salarios, educación, etc.)
do "$code/02_base completa y variables derivadas.do"

* Paso 3: Generación de estadísticas, tablas y gráficos descriptivos
do "$code/03_descriptivos_tablas.do"

* Paso 4: Ejecución de regresiones 
do "$code/04_regresiones_y_resultados.do"

* --- Finalizar proceso --- *
log close
display "Proceso finalizado con éxito para el Grupo B"