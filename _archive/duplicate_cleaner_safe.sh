#!/bin/bash

# ==============================================================================
# duplicate_cleaner_safe.sh
#
# Detecta y gestiona archivos duplicados en un NAS Synology.
# Prioriza la seguridad de los datos, moviendo duplicados a una carpeta de
# respaldo en lugar de eliminarlos.
#
# Autor: Generado por IA para Edu
# Versión: 2.0 (NAS-Optimized)
# ==============================================================================

set -euo pipefail

# --- Configuración por Defecto ---
SCRIPT_NAME=$(basename "$0")
DRY_RUN=true
VERBOSE=false

# Rutas específicas del NAS Synology
LOG_DIR="/volume1/media/_scripts/logs"
DUPLICATE_FOLDER="/volume1/Backup/_photo_duplicates"
MAX_LOG_FILES=10
DIRECTORIES=()

# Se inicializará después de parsear argumentos
LOG_FILE=""

# Colores para una salida más clara
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# --- Funciones del Script ---

# Muestra la ayuda del script
show_help() {
    cat << EOF
Uso: $SCRIPT_NAME [OPCIONES] DIRECTORIO1 [DIRECTORIO2...]

DESCRIPCIÓN:
    Detecta archivos duplicados en los directorios especificados basándose en su
    contenido (hash MD5). El script está diseñado para ser seguro:
    - Mantiene siempre el archivo más antiguo (original).
    - Mueve los duplicados más recientes a una carpeta de respaldo.
    - **NUNCA ELIMINA ARCHIVOS AUTOMÁTICAMENTE.**

OPCIONES:
    --run              Ejecuta la operación de mover duplicados. Por defecto, el
                       script se ejecuta en modo de simulación (dry-run).
    -v, --verbose      Habilita la salida detallada en la consola.
    -h, --help         Muestra este menú de ayuda.
    --log-dir DIR      Especifica un directorio de logs alternativo.
    --duplicate-dir DIR Especifica una carpeta de respaldo alternativa.

MODOS DE OPERACIÓN:
    1. Modo Simulación (por defecto):
       Analiza los archivos y genera un reporte detallado de los duplicados
       encontrados, pero no realiza ningún cambio en el sistema de archivos.
       Ejemplo: $SCRIPT_NAME /volume1/photo/2023

    2. Modo Ejecución (--run):
       Después del análisis, mueve los archivos duplicados a la carpeta de
       respaldo, preservando su estructura de directorios original.
       Ejemplo: $SCRIPT_NAME --run /volume1/photo/2023

UBICACIONES IMPORTANTES:
    - Logs: $LOG_DIR
    - Backups: $DUPLICATE_FOLDER

NOTAS DE SEGURIDAD:
    - La opción de eliminación ha sido eliminada permanentemente.
    - Los archivos movidos a la carpeta de respaldo incluyen un timestamp en su
      nombre para evitar sobreescrituras y facilitar su identificación.
EOF
}

# Registra mensajes en el archivo de log y opcionalmente en la consola
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Siempre escribe en el archivo de log si está inicializado
    if [[ -n "$LOG_FILE" ]]; then
        echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
    fi

    # Muestra en consola si el modo verbose está activo o si es un error
    if [[ "$VERBOSE" == true ]] || [[ "$level" == "ERROR" ]]; then
        case "$level" in
            "ERROR") echo -e "${RED}[$level]${NC} $message" >&2 ;;
            "WARN")  echo -e "${YELLOW}[$level]${NC} $message" ;;
            "INFO")  echo -e "${GREEN}[$level]${NC} $message" ;;
            *)       echo -e "${BLUE}[$level]${NC} $message" ;;
        esac
    fi
}

# Inicializa y rota los archivos de log
setup_logging() {
    # Crear directorio de logs si no existe
    if ! mkdir -p "$LOG_DIR"; then
        echo -e "${RED}[ERROR]${NC} No se pudo crear el directorio de logs: $LOG_DIR" >&2
        echo -e "${RED}[ERROR]${NC} Verifica los permisos o la disponibilidad del volumen." >&2
        exit 1
    fi

    # Define el nombre del archivo de log para esta ejecución
    LOG_FILE="$LOG_DIR/duplicates_$(date +%Y%m%d_%H%M%S).log"
    touch "$LOG_FILE" # Asegura que el archivo existe desde el principio

    # Rotar logs antiguos
    local log_files
    log_files=$(ls -1t "$LOG_DIR"/duplicates_*.log 2>/dev/null)
    local log_count
    log_count=$(echo "$log_files" | wc -l)

    if (( log_count > MAX_LOG_FILES )); then
        log "INFO" "Rotando logs. Se conservarán los últimos $MAX_LOG_FILES."
        echo "$log_files" | tail -n +$((MAX_LOG_FILES + 1)) | xargs -r rm -f
    fi
}

# Valida que los directorios de entrada existan y sean legibles
validate_directories() {
    if (( ${#DIRECTORIES[@]} == 0 )); then
        log "ERROR" "No se especificó ningún directorio para analizar."
        show_help
        exit 1
    fi

    local valid_dirs=()
    for dir in "${DIRECTORIES[@]}"; do
        if [[ ! -d "$dir" ]]; then
            log "ERROR" "El directorio no existe: $dir"
            exit 1
        fi
        if [[ ! -r "$dir" ]]; then
            log "ERROR" "No se tienen permisos de lectura para el directorio: $dir"
            exit 1
        fi
        # Convierte a ruta absoluta para consistencia
        valid_dirs+=("$(realpath "$dir")")
    done
    DIRECTORIES=("${valid_dirs[@]}")
}

# Procesa los archivos, calcula hashes y agrupa duplicados
find_and_group_duplicates() {
    log "INFO" "Iniciando la fase de análisis. Esto puede tardar."
    
    # Los arrays asociativos requieren Bash 4+ (estándar en Synology)
    declare -A md5_map
    declare -A file_metadata

    local total_files=0
    local processed_files=0

    # Primero, contamos el total de archivos para mostrar el progreso
    for dir in "${DIRECTORIES[@]}"; do
        log "INFO" "Contando archivos en: $dir"
        local count
        count=$(find "$dir" -type f -print | wc -l)
        ((total_files += count))
    done
    log "INFO" "Total de archivos a analizar: $total_files"

    if (( total_files == 0 )); then
        log "WARN" "No se encontraron archivos en los directorios especificados."
        return
    fi

    # Ahora, procesamos cada archivo
    local find_output
    find_output=$(find "${DIRECTORIES[@]}" -type f -print0)

    while IFS= read -r -d '' file; do
        ((processed_files++))

        if (( processed_files % 100 == 0 )); then
            log "INFO" "Progreso: $processed_files de $total_files archivos analizados..."
        fi

        local size
        size=$(stat -c %s "$file")
        
        # Omitir archivos vacíos
        if (( size == 0 )); then
            log "WARN" "Omitiendo archivo vacío: $file"
            continue
        fi

        local md5
        md5=$(md5sum "$file" | cut -d' ' -f1)

        if [[ -z "$md5" ]]; then
            log "ERROR" "No se pudo calcular el hash MD5 para: $file"
            continue
        fi

        local mtime
        mtime=$(stat -c %Y "$file")

        # Almacenar metadatos y agrupar por hash
        file_metadata["$file"]="${mtime}:${size}"
        md5_map["$md5"]="${md5_map[$md5]:-}|${file}"
    done <<< "$find_output"

    log "INFO" "Análisis completado. Se procesaron $processed_files archivos."
    process_found_duplicates md5_map file_metadata
}

# Analiza los grupos de duplicados y coordina la acción a tomar
process_found_duplicates() {
    local -n md5_map=$1
    local -n file_metadata=$2

    declare -A report_data
    local duplicate_groups_count=0
    local total_duplicates_count=0
    local total_wasted_space=0
    local files_to_move=()

    log "INFO" "Identificando originales y duplicados..."

    for md5 in "${!md5_map[@]}"; do
        local files_str="${md5_map[$md5]#|}" # Eliminar el pipe inicial
        
        # Convertir la cadena de archivos en un array
        IFS='|' read -r -a files <<< "$files_str"

        if (( ${#files[@]} <= 1 )); then
            continue # No es un duplicado
        fi

        ((duplicate_groups_count++))
        
        local oldest_file=""
        local oldest_mtime=9999999999 # Un timestamp muy futuro

        # Encontrar el archivo original (el más antiguo)
        for file in "${files[@]}"; do
            local mtime="${file_metadata[$file]%:*}"
            if (( mtime < oldest_mtime )); then
                oldest_mtime=$mtime
                oldest_file=$file
            fi
        done

        local original_size="${file_metadata[$oldest_file]#*:}"
        report_data["$md5,original"]="$oldest_file"
        
        local group_duplicates_str=""
        # Identificar los duplicados (todos menos el más antiguo)
        for file in "${files[@]}"; do
            if [[ "$file" != "$oldest_file" ]]; then
                ((total_duplicates_count++))
                ((total_wasted_space += original_size))
                files_to_move+=("$file")
                group_duplicates_str="${group_duplicates_str}|${file}"
            fi
        done
        report_data["$md5,duplicates"]="${group_duplicates_str#|}"
    done

    # Generar y mostrar el reporte
    generate_report report_data "$duplicate_groups_count" "$total_duplicates_count" "$total_wasted_space"

    # Ejecutar la acción de mover si no estamos en modo dry-run
    if (( total_duplicates_count > 0 )); then
        if [[ "$DRY_RUN" == false ]]; then
            move_duplicates "${files_to_move[@]}"
        else
            log "INFO" "Modo simulación. No se moverá ningún archivo."
            echo -e "\n${YELLOW}Este es un reporte de simulación. Para mover los duplicados, ejecute el script con la opción --run.${NC}"
        fi
    else
        log "INFO" "¡Excelente! No se encontraron archivos duplicados."
    fi
}

# Genera un reporte detallado y lo guarda en un archivo
generate_report() {
    local -n report_data=$1
    local groups_count=$2
    local duplicates_count=$3
    local wasted_space=$4
    local report_file="$LOG_DIR/report_$(date +%Y%m%d_%H%M%S).txt"

    log "INFO" "Generando reporte en: $report_file"

    {
        echo "================================================="
        echo "      REPORTE DE ARCHIVOS DUPLICADOS"
        echo "================================================="
        echo "Fecha de Análisis: $(date)"
        echo "Directorios Analizados: ${DIRECTORIES[*]}"
        echo "-------------------------------------------------"
        echo
    } > "$report_file"

    for key in "${!report_data[@]}"; do
        if [[ "$key" == *,original ]]; then
            local md5="${key%,original}"
            local original_file="${report_data[$key]}"
            local duplicates_str="${report_data[$md5,duplicates]}"
            local size
            size=$(stat -c %s "$original_file")
            local human_size
            human_size=$(numfmt --to=iec-i --suffix=B --format="%.2f" "$size")

            {
                echo "--- Grupo de Duplicados (Hash: $md5) ---"
                echo "    Tamaño por archivo: $human_size"
                echo "    ORIGINAL (se conserva):"
                echo "        - $original_file"
                echo "    DUPLICADOS (a mover):"
            } >> "$report_file"

            IFS='|' read -r -a duplicate_files <<< "$duplicates_str"
            for dup_file in "${duplicate_files[@]}"; do
                echo "        - $dup_file" >> "$report_file"
            done
            echo >> "$report_file"
        fi
    done

    local human_wasted_space
    human_wasted_space=$(numfmt --to=iec-i --suffix=B --format="%.2f" "$wasted_space")

    {
        echo "================================================="
        echo "      RESUMEN DEL ANÁLISIS"
        echo "================================================="
        echo "Grupos de duplicados encontrados: $groups_count"
        echo "Total de archivos duplicados:     $duplicates_count"
        echo "Espacio total por mover:          $human_wasted_space"
        echo "================================================="
    } >> "$report_file"

    # Mostrar resumen en consola
    echo -e "\n${BLUE}--- Resumen del Análisis ---${NC}"
    echo -e "Grupos de duplicados: ${GREEN}$groups_count${NC}"
    echo -e "Archivos duplicados:  ${GREEN}$duplicates_count${NC}"
    echo -e "Espacio por mover:    ${GREEN}$human_wasted_space${NC}"
    echo -e "Reporte detallado en: ${YELLOW}$report_file${NC}"
}

# Mueve los archivos duplicados a la carpeta de respaldo
move_duplicates() {
    local files_to_move=("$@")
    local moved_count=0
    local error_count=0

    log "INFO" "Iniciando el movimiento de ${#files_to_move[@]} archivos duplicados a $DUPLICATE_FOLDER"
    echo -e "\n${BLUE}--- Moviendo Archivos Duplicados ---${NC}"

    if ! mkdir -p "$DUPLICATE_FOLDER"; then
        log "ERROR" "No se pudo crear la carpeta de respaldo: $DUPLICATE_FOLDER. Abortando."
        return 1
    fi

    for file in "${files_to_move[@]}"; do
        # Preservar la estructura de directorios relativa a /volume1/
        local relative_path="${file#/volume1/}"
        local dest_dir="$DUPLICATE_FOLDER/$(dirname "$relative_path")"
        
        if ! mkdir -p "$dest_dir"; then
            log "ERROR" "No se pudo crear el subdirectorio de respaldo: $dest_dir"
            ((error_count++))
            continue
        fi

        local filename
        filename=$(basename "$file")
        local timestamp
        timestamp=$(date +%Y%m%d_%H%M%S)
        local dest_file="$dest_dir/${timestamp}_${filename}"

        if mv "$file" "$dest_file"; then
            log "INFO" "MOVIDO: '$file' -> '$dest_file'"
            ((moved_count++))
        else
            log "ERROR" "FALLO al mover '$file'"
            ((error_count++))
        fi
    done

    log "INFO" "Movimiento completado. Movidos: $moved_count, Errores: $error_count."
    echo -e "\n${GREEN}--- Resumen del Movimiento ---${NC}"
    echo "Archivos movidos exitosamente: $moved_count"
    echo "Errores durante el movimiento: $error_count"
    echo "Los archivos movidos se encuentran en: $DUPLICATE_FOLDER"
}

# --- Función Principal ---
main() {
    # Parsear argumentos de línea de comandos
    while [[ $# -gt 0 ]]; do
        case $1 in
            --run)
                DRY_RUN=false
                shift
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            --log-dir)
                LOG_DIR="$2"
                shift 2
                ;;
            --duplicate-dir)
                DUPLICATE_FOLDER="$2"
                shift 2
                ;;
            -*)
                echo "Error: Opción desconocida: $1" >&2
                show_help
                exit 1
                ;;
            *)
                DIRECTORIES+=("$1")
                shift
                ;;
        esac
    done

    # Configurar logging
    setup_logging

    log "INFO" "=== INICIO DE EJECUCIÓN: $SCRIPT_NAME ==="
    log "INFO" "Modo de operación: $([[ "$DRY_RUN" == true ]] && echo "Simulación (Dry-Run)" || echo "Ejecución (Run)")"

    # Validar directorios y comandos necesarios
    validate_directories
    for cmd in find md5sum stat realpath numfmt; do
        if ! command -v "$cmd" >/dev/null; then
            log "ERROR" "Comando esencial no encontrado: '$cmd'. Abortando."
            exit 1
        fi
    done

    # Iniciar el proceso
    find_and_group_duplicates

    log "INFO" "=== EJECUCIÓN FINALIZADA ==="
    echo -e "\n${GREEN}Proceso finalizado. Revisa el log para más detalles: $LOG_FILE${NC}"
}

# --- Punto de Entrada ---
# Capturar interrupciones para un cierre limpio
trap 'log "WARN" "Script interrumpido por el usuario."; exit 130' INT TERM

# Ejecutar la función principal
main "$@"
