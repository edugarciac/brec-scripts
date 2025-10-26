#!/bin/bash

# Script para mover archivos con "conflict" en el nombre a directorio de conflictos
# Versión: 1.0

set -o errexit
set -o nounset
set -o pipefail
shopt -s nullglob

DEFAULT_SOURCE_DIR="/volume1/photo"
DEFAULT_CONFLICT_DIR="/volume1/Backup/_photo_conflicts"
LOG_DIR="/volume1/media/_scripts/logs"
LOG_FILE="$LOG_DIR/move_conflicts_$(date +%Y%m%d_%H%M%S).log"

SOURCE_DIR=""
CONFLICT_DIR=""
DRY_RUN=false

MOVED_COUNT=0
ERROR_COUNT=0
PROCESSED_COUNT=0

show_help() {
    cat <<EOF
Uso: $0 [opciones] [directorio_origen] [directorio_conflictos]

DESCRIPCIÓN:
  Mueve todos los archivos que contengan "_conflict_" en su nombre desde el
  directorio origen al directorio de conflictos, manteniendo la estructura año/año-mes

OPCIONES:
  -h, --help              Mostrar esta ayuda
  -n, --dry-run           Modo de prueba (no mover archivos realmente)

DIRECTORIOS POR DEFECTO:
  Origen: $DEFAULT_SOURCE_DIR
  Conflictos: $DEFAULT_CONFLICT_DIR

EJEMPLO:
  $0                              # Usar directorios por defecto
  $0 -n                           # Modo prueba con directorios por defecto
  $0 /ruta/origen /ruta/destino   # Especificar directorios personalizados
EOF
}

log() {
    local level="$1"
    local msg="$2"
    local timestamp="[$(date '+%Y-%m-%d %H:%M:%S')]"
    if [ "$DRY_RUN" = true ] && [ "$level" = "INFO" ]; then
        echo "$timestamp [$level] [DRY-RUN] $msg" | tee -a "$LOG_FILE"
    else
        echo "$timestamp [$level] $msg" | tee -a "$LOG_FILE"
    fi
}

# Procesar argumentos
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help)
            show_help; exit 0 ;;
        -n|--dry-run)
            DRY_RUN=true; shift ;;
        -*) 
            echo "Opción desconocida: $1"; show_help; exit 1 ;;
        *)
            if [ -z "$SOURCE_DIR" ]; then SOURCE_DIR="$1"
            elif [ -z "$CONFLICT_DIR" ]; then CONFLICT_DIR="$1"
            else echo "Demasiados argumentos"; show_help; exit 1
            fi
            shift ;;
    esac
done

SOURCE_DIR="${SOURCE_DIR:-$DEFAULT_SOURCE_DIR}"
CONFLICT_DIR="${CONFLICT_DIR:-$DEFAULT_CONFLICT_DIR}"

# Crear directorio de logs y limpiar logs antiguos
mkdir -p "$LOG_DIR"
ls -t "$LOG_DIR"/move_conflicts_*.log 2>/dev/null | tail -n +16 | xargs -r rm -f 2>/dev/null

if [ "$DRY_RUN" = true ]; then log INFO "=== MODO PRUEBA ACTIVADO - NO SE MOVERAN ARCHIVOS ==="; fi
log INFO "=== Iniciando script de movimiento de conflictos v1.0 ==="
log INFO "Directorio origen: $SOURCE_DIR"
log INFO "Directorio conflictos: $CONFLICT_DIR"

# Verificar directorio origen
if [ ! -d "$SOURCE_DIR" ]; then 
    log ERROR "Directorio origen no existe: $SOURCE_DIR"
    exit 1
fi

# Crear directorio de conflictos si no existe
if [ "$DRY_RUN" = false ]; then
    mkdir -p "$CONFLICT_DIR"
fi

is_media_file() {
    local file="$1"
    local name=$(basename "$file")
    local ext="${name##*.}"
    ext=$(echo "$ext" | tr '[:upper:]' '[:lower:]')
    
    case "$ext" in
        jpg|jpeg|png|gif|bmp|tiff|tif|webp|heic|heif|raw|cr2|cr3|nef|arw|dng|jfif) return 0;;
        mp4|avi|mov|mkv|wmv|flv|webm|m4v|3gp|3g2|mts|m2ts|ts|vob|asf|rm|rmvb|ogv) return 0;;
        *) return 1;;
    esac
}

get_file_date() {
    local file="$1"
    local date_str=""
    
    # Intentar obtener fecha de metadatos EXIF si exiftool está disponible
    if command -v exiftool >/dev/null 2>&1; then
        for tag in DateTimeOriginal CreateDate ModifyDate; do
            date_str=$(exiftool -$tag -d "%Y-%m-%d %H:%M:%S" -S -s "$file" 2>/dev/null | head -1)
            if [ -n "$date_str" ] && [[ $date_str =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2} ]]; then
                local year=${date_str%%-*}
                if [ "$year" -gt 1990 ] && [ "$year" -le $(date +%Y) ]; then
                    echo "$date_str"
                    return 0
                fi
            fi
        done
    fi
    
    # Intentar fecha de creación del archivo
    local birth_date=$(stat -c %w "$file" 2>/dev/null)
    if [ -n "$birth_date" ] && [ "$birth_date" != "-" ]; then
        echo $(date -d "$birth_date" "+%Y-%m-%d %H:%M:%S")
        return 0
    fi
    
    # Usar fecha de modificación como último recurso
    local mod_date=$(stat -c %y "$file" | cut -d'.' -f1)
    if date -d "$mod_date" >/dev/null 2>&1; then
        echo "$mod_date"
        return 0
    fi
    
    # Fecha por defecto
    echo "2000-01-01 00:00:00"
}

process_conflict_file() {
    local file="$1"
    local filename=$(basename "$file")
    
    # Verificar que el archivo contiene "conflict" en el nombre
    if [[ "$filename" != *"conflict"* ]]; then
        return 0
    fi
    
    # Verificar que es un archivo multimedia
    if ! is_media_file "$file"; then
        return 0
    fi
    
    PROCESSED_COUNT=$((PROCESSED_COUNT+1))
    
    # Obtener fecha del archivo
    local file_date=$(get_file_date "$file")
    local year=$(date -d "$file_date" +%Y 2>/dev/null || stat -c %y "$file" | cut -d'-' -f1)
    local month=$(date -d "$file_date" +%m 2>/dev/null || stat -c %y "$file" | cut -d'-' -f2)
    
    # Construir ruta de destino
    local conflict_year_dir="$CONFLICT_DIR/$year"
    local conflict_month_dir="$conflict_year_dir/$year-$month"
    local dest_file="$conflict_month_dir/$filename"
    
    log INFO "Procesando archivo con conflicto: $filename"
    log INFO "  - Ruta origen: $file"
    log INFO "  - Fecha detectada: $file_date"
    log INFO "  - Destino: conflictos/$year/$year-$month/$filename"
    
    if [ "$DRY_RUN" = false ]; then
        # Crear directorio de destino
        if ! mkdir -p "$conflict_month_dir"; then
            log ERROR "No se pudo crear directorio: $conflict_month_dir"
            ERROR_COUNT=$((ERROR_COUNT+1))
            return 1
        fi
        
        # Mover archivo
        if mv "$file" "$dest_file" 2>/dev/null; then
            log INFO "✓ Archivo movido exitosamente"
            MOVED_COUNT=$((MOVED_COUNT+1))
        else
            log ERROR "✗ Error moviendo archivo: $filename"
            ERROR_COUNT=$((ERROR_COUNT+1))
        fi
    else
        log INFO "✓ Archivo se movería (modo prueba)"
        MOVED_COUNT=$((MOVED_COUNT+1))
    fi
    
    echo # Línea en blanco para separar entradas
}

process_directory() {
    local dir="$1"
    
    log INFO "Explorando directorio: $dir"
    
    # Procesar archivos en el directorio actual
    for file in "$dir"/*; do
        [ -e "$file" ] || continue
        
        if [ -f "$file" ]; then
            process_conflict_file "$file"
        elif [ -d "$file" ]; then
            # Omitir directorios del sistema y directorios de conflictos/duplicados
            local dirname=$(basename "$file")
            case "$dirname" in
                @eaDir|"#recycle"|@tmp|_photo_conflicts|_photo_duplicates) 
                    continue ;;
            esac
            
            # Recursión en subdirectorios
            process_directory "$file"
        fi
    done
}

cleanup_empty_dirs() {
    local base_dir="$1"
    local removed=1
    local pass=1
    local total_removed=0
    
    if [ "$DRY_RUN" = true ]; then
        log INFO "Se limpiarían directorios vacíos del directorio origen"
        return
    fi
    
    log INFO "Limpiando directorios vacíos..."
    
    while [ $removed -gt 0 ] && [ $pass -le 10 ]; do
        removed=0
        while IFS= read -r -d $'\0' d; do
            if [ "$d" != "$base_dir" ] && [ -z "$(ls -A "$d" 2>/dev/null)" ]; then
                if rmdir "$d" 2>/dev/null; then
                    log INFO "Eliminado directorio vacío: $d"
                    removed=$((removed+1))
                fi
            fi
        done < <(find "$base_dir" -mindepth 1 -type d -print0 2>/dev/null | sort -rz)
        
        total_removed=$((total_removed+removed))
        pass=$((pass+1))
    done
    
    if [ $total_removed -gt 0 ]; then
        log INFO "Limpieza completada: $total_removed directorios eliminados"
    else
        log INFO "No había directorios vacíos para eliminar"
    fi
}

# Inicio del procesamiento
log INFO "Iniciando búsqueda de archivos con '_conflict_' en el nombre..."
process_directory "$SOURCE_DIR"

# Limpiar directorios vacíos solo si se movieron archivos
if [ $MOVED_COUNT -gt 0 ]; then
    cleanup_empty_dirs "$SOURCE_DIR"
fi

# Resumen final
log INFO "=== RESUMEN FINAL ==="
log INFO "Archivos con '_conflict_' encontrados: $PROCESSED_COUNT"
if [ "$DRY_RUN" = true ]; then
    log INFO "Archivos que se moverían: $MOVED_COUNT"
else
    log INFO "Archivos movidos exitosamente: $MOVED_COUNT"
fi
log INFO "Errores encontrados: $ERROR_COUNT"
log INFO "Log guardado en: $LOG_FILE"

# Mostrar resumen en consola
cat <<EOF

=== RESUMEN DE MOVIMIENTO DE CONFLICTOS ===
- Archivos con '_conflict_' procesados: $PROCESSED_COUNT
- Archivos movidos: $MOVED_COUNT
- Errores: $ERROR_COUNT
- Log detallado: $LOG_FILE

EOF

if [ $ERROR_COUNT -gt 0 ]; then
    echo "⚠️  Se encontraron errores. Revisa el log para más detalles."
    exit 1
elif [ $MOVED_COUNT -gt 0 ]; then
    if [ "$DRY_RUN" = true ]; then
        echo "✅ Modo prueba completado. Los archivos están listos para moverse."
    else
        echo "✅ Movimiento completado exitosamente."
    fi
else
    echo "ℹ️  No se encontraron archivos con '_conflict_' en el nombre."
fi
