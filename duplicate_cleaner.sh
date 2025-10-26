#!/bin/bash

# Script: duplicate_cleaner.sh
# Objetivo: Detectar archivos duplicados por MD5, conservar el más antiguo y mover los duplicados
# Fecha: 2025-09-17
# Hora: 19:54 CEST
# Versión: Memory-efficient version using temporary files - FIXED

set -euo pipefail

# Configuración
LOG_DIR="/volume1/media/_scripts/logs/duplicate_cleaner"
DUPLICATE_FOLDER="/volume1/Backup/_photo_duplicfsdftes"
LOG_FILE="$LOG_DIR/duplicate_cleaner_$(date +%Y%m%d_%H%M%S).log"
TEMP_FILE="/tmp/duplicate_analysis_$$"

# Crear directorios necesarios
mkdir -p "$LOG_DIR" "$DUPLICATE_FOLDER"

# Función de log simplificada
log() {
    local msg="$1"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $msg" | tee -a "$LOG_FILE"
}

# Cleanup function
cleanup() {
    rm -f "$TEMP_FILE"*
    log "Limpieza completada"
}
trap cleanup EXIT

# Validar argumentos
if [[ $# -lt 1 ]]; then
    log "ERROR: Debes indicar al menos un directorio a analizar."
    exit 1
fi

log "Inicio de análisis en: $*"

# Contadores para resumen
total_groups=0
total_moved=0
files_processed=0

# Fase 1: Generar archivo temporal con MD5|mtime|filepath
log "Fase 1: Calculando MD5 para todos los archivos..."
> "$TEMP_FILE"

for dir in "$@"; do
    log "Analizando directorio: $dir"
    
    # Usar un archivo temporal para evitar problemas con subshells
    find "$dir" -type f -print0 > "${TEMP_FILE}_files"
    
    while IFS= read -r -d '' file; do
        # Ignorar ficheros internos de Synology y ocultos
        if [[ "$file" == *"@eaDir"* ]] || [[ "$file" == *".@__thumb"* ]] || [[ "$file" == *".DS_Store"* ]] || [[ $(basename "$file") == .* ]]; then
            continue
        fi
        
        if [[ -f "$file" ]]; then
            # Calcular MD5 y fecha de modificación
            if md5=$(md5sum "$file" 2>/dev/null | awk '{print $1}') && mtime=$(stat -c %Y "$file" 2>/dev/null); then
                echo "$md5|$mtime|$file" >> "$TEMP_FILE"
                ((files_processed++))
                
                # Mostrar progreso cada 1000 archivos
                if (( files_processed % 1000 == 0 )); then
                    log "Progreso: $files_processed archivos procesados"
                fi
            else
                log "ERROR procesando: $file"
            fi
        fi
    done < "${TEMP_FILE}_files"
    
    rm -f "${TEMP_FILE}_files"
done

log "Total archivos procesados: $files_processed"

# Verificar que el archivo temporal tiene contenido
if [[ ! -s "$TEMP_FILE" ]]; then
    log "ERROR: No se encontraron archivos válidos para procesar"
    exit 1
fi

# Fase 2: Identificar duplicados agrupando por MD5
log "Fase 2: Identificando duplicados..."

# Ordenar por MD5 para agrupar duplicados juntos
sort "$TEMP_FILE" > "${TEMP_FILE}_sorted"

# Función para procesar un grupo de duplicados
process_duplicate_group() {
    local md5="$1"
    shift
    local group=("$@")
    
    ((total_groups++))
    
    # Encontrar archivo más antiguo (menor timestamp)
    local oldest_file=""
    local oldest_mtime=9999999999
    
    for entry in "${group[@]}"; do
        IFS='|' read -r mtime filepath <<< "$entry"
        if (( mtime < oldest_mtime )); then
            oldest_mtime=$mtime
            oldest_file=$filepath
        fi
    done
    
    log "Grupo duplicado #$total_groups MD5: $md5"
    log "  Original (más antiguo): $oldest_file"
    
    # Mover duplicados (todos excepto el más antiguo)
    for entry in "${group[@]}"; do
        IFS='|' read -r mtime filepath <<< "$entry"
        if [[ "$filepath" != "$oldest_file" ]]; then
            # Construir ruta de destino preservando estructura
            local rel_path="${filepath#/volume1/}"
            local dest_dir="$DUPLICATE_FOLDER/$(dirname "$rel_path")"
            mkdir -p "$dest_dir"
            local dest_file="$dest_dir/$(basename "$filepath")"
            
            # Evitar sobrescritura añadiendo timestamp si es necesario
            if [[ -f "$dest_file" ]]; then
                dest_file="${dest_file}.$(date +%Y%m%d_%H%M%S)"
            fi
            
            if mv "$filepath" "$dest_file" 2>/dev/null; then
                log "  MOVIDO: $filepath -> $dest_file"
                ((total_moved++))
            else
                log "  ERROR: No se pudo mover $filepath"
            fi
        fi
    done
}

# Procesar grupos de duplicados
current_md5=""
current_group=()

while IFS='|' read -r md5 mtime filepath; do
    if [[ "$md5" != "$current_md5" ]]; then
        # Procesar grupo anterior si tenía duplicados
        if [[ ${#current_group[@]} -gt 1 ]]; then
            process_duplicate_group "$current_md5" "${current_group[@]}"
        fi
        
        # Iniciar nuevo grupo
        current_md5="$md5"
        current_group=("$mtime|$filepath")
    else
        # Añadir al grupo actual
        current_group+=("$mtime|$filepath")
    fi
done < "${TEMP_FILE}_sorted"

# Procesar último grupo si tenía duplicados
if [[ ${#current_group[@]} -gt 1 ]]; then
    process_duplicate_group "$current_md5" "${current_group[@]}"
fi

# Mostrar resumen final
log "========================================="
log "RESUMEN DE LA OPERACION"
log "========================================="
log "Archivos analizados: $files_processed"
log "Grupos de duplicados encontrados: $total_groups"
log "Archivos movidos a duplicados: $total_moved"
log "Directorio de duplicados: $DUPLICATE_FOLDER"
log "Log completo en: $LOG_FILE"
log "========================================="

log "Análisis completado exitosamente."
