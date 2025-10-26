#!/bin/bash

# Script para organizar archivos multimedia en Synology NAS
# Versión: 3.9 - Mantiene estructura de carpetas para archivos no multimedia

set -o errexit
set -o nounset
set -o pipefail
shopt -s nullglob

DEFAULT_SOURCE_DIR="/volume1/photo/MobileBackup"
DEFAULT_DEST_DIR="/volume1/photo"
CONFLICT_DIR="/volume1/Backup/_photo_conflicts"
OTHER_FILES_DIR="/volume1/Backup/other_files"
LOG_DIR="/volume1/media/_scripts/logs"
LOG_FILE="$LOG_DIR/media_organizer_$(date +%Y%m%d_%H%M%S).log"

SOURCE_DIR=""
DEST_DIR=""
DRY_RUN=false
START_DATE=""
END_DATE=""

MOVED_COUNT=0
SAME_COUNT=0
ERROR_COUNT=0
PROCESSED_COUNT=0
CONFLICT_COUNT=0
DUPLICATE_COUNT=0

show_help() {
    cat <<EOF
Uso: $0 [opciones] [directorio_origen] [directorio_destino]

OPCIONES:
  -h, --help              Mostrar esta ayuda
  -n, --dry-run           Modo de prueba (no mover archivos realmente)
  -s, --start-date FECHA  Procesar solo archivos desde esta fecha (YYYY-MM-DD)
  -e, --end-date FECHA    Procesar solo archivos hasta esta fecha (YYYY-MM-DD)

DIRECTORIOS POR DEFECTO:
  Origen: $DEFAULT_SOURCE_DIR
  Destino: $DEFAULT_DEST_DIR
  Conflictos: $CONFLICT_DIR
  Otros Archivos: $OTHER_FILES_DIR

MEJORAS v3.9:
  - Comparación de archivos por tamaño para detectar duplicados.
  - Si el tamaño del archivo de origen y de destino es idéntico, se elimina el de origen.
  - Los archivos que no son ni imagen ni video se mueven al directorio '$OTHER_FILES_DIR',
    manteniendo la estructura de carpetas original.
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
        -s|--start-date)
            START_DATE="$2"; shift 2 ;;
        -e|--end-date)
            END_DATE="$2"; shift 2 ;;
        -*) echo "Opción desconocida: $1"; show_help; exit 1 ;;
        *)
            if [ -z "$SOURCE_DIR" ]; then SOURCE_DIR="$1"
            elif [ -z "$DEST_DIR" ]; then DEST_DIR="$1"
            else echo "Demasiados argumentos"; show_help; exit 1
            fi
            shift ;;
    esac
done

SOURCE_DIR="${SOURCE_DIR:-$DEFAULT_SOURCE_DIR}"
DEST_DIR="${DEST_DIR:-$DEFAULT_DEST_DIR}"

if [ -n "$START_DATE" ]; then
    START_TIMESTAMP=$(date -d "$START_DATE" +%s 2>/dev/null || { echo "Fecha inválida"; exit 1; })
fi
if [ -n "$END_DATE" ]; then
    END_TIMESTAMP=$(date -d "$END_DATE" +%s 2>/dev/null || { echo "Fecha inválida"; exit 1; })
fi

mkdir -p "$LOG_DIR"
ls -t "$LOG_DIR"/media_organizer_*.log 2>/dev/null | tail -n +16 | xargs -r rm -f 2>/dev/null

if [ "$DRY_RUN" = true ]; then log INFO "=== MODO PRUEBA ACTIVADO - NO SE MOVERAN ARCHIVOS ==="; fi
log INFO "=== Iniciando script v3.9 ==="
log INFO "Origen: $SOURCE_DIR"
log INFO "Destino: $DEST_DIR"

if [ ! -d "$SOURCE_DIR" ]; then log ERROR "Directorio origen no existe"; exit 1; fi
if [ "$DRY_RUN" = false ]; then 
    mkdir -p "$DEST_DIR"
    mkdir -p "$CONFLICT_DIR"
    mkdir -p "$OTHER_FILES_DIR"
fi

is_media_file() {
    local file="$1" name ext
    name=$(basename "$file")
    case "$name" in .*|@eaDir*|Thumbs.db|.DS_Store|"#recycle"*|@tmp*) return 1;; esac
    ext="${name##*.}"; ext=$(echo "$ext" | tr '[:upper:]' '[:lower:]')
    case "$ext" in
        jpg|jpeg|png|gif|bmp|tiff|tif|webp|heic|heif|raw|cr2|cr3|nef|arw|dng|jfif) return 0;;
        mp4|avi|mov|mkv|wmv|flv|webm|m4v|3gp|3g2|mts|m2ts|ts|vob|asf|rm|rmvb|ogv) return 0;;
        *) return 1;;
    esac
}

get_file_date() {
    local file="$1" date_str=""
    if command -v exiftool >/dev/null 2>&1; then
        for tag in DateTimeOriginal CreateDate ModifyDate; do
            date_str=$(exiftool -$tag -d "%Y-%m-%d %H:%M:%S" -S -s "$file" 2>/dev/null | head -1)
            if [ -n "$date_str" ] && [[ $date_str =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2} ]]; then
                local year=${date_str%%-*}
                if [ "$year" -gt 1990 ] && [ "$year" -le $(date +%Y) ]; then
                    echo "$date_str"; return 0
                fi
            fi
        done
    fi
    local birth_date=$(stat -c %w "$file" 2>/dev/null)
    if [ -n "$birth_date" ] && [ "$birth_date" != "-" ]; then echo $(date -d "$birth_date" "+%Y-%m-%d %H:%M:%S"); return 0; fi
    local mod_date=$(stat -c %y "$file" | cut -d'.' -f1)
    if date -d "$mod_date" >/dev/null 2>&1; then echo "$mod_date"; return 0; fi
    echo "2000-01-01 00:00:00"
}

is_date_in_range() {
    local ts=$(date -d "$1" +%s 2>/dev/null || echo "")
    [ -z "$ts" ] && return 0
    [ -n "${START_TIMESTAMP:-}" ] && [ "$ts" -lt "$START_TIMESTAMP" ] && return 1
    [ -n "${END_TIMESTAMP:-}" ] && [ "$ts" -gt "$END_TIMESTAMP" ] && return 1
    return 0
}

generate_conflict_name() {
    local base_dir="$1"
    local filename="$2"
    local base="${filename%.*}"
    local ext="${filename##*.}"
    local new_filename="${base}_conflict.${ext}"
    local i=1
    
    while [ -e "$base_dir/$new_filename" ]; do
        i=$((i+1))
        new_filename="${base}_conflict_${i}.${ext}"
    done
    
    echo "$new_filename"
}

process_file() {
    local file="$1" filename relative_path dest_dir dest_file
    filename=$(basename "$file"); PROCESSED_COUNT=$((PROCESSED_COUNT+1))

    # Si no es un archivo multimedia, moverlo a la carpeta de otros archivos
    if ! is_media_file "$file"; then
        relative_path="${file#$SOURCE_DIR/}"
        dest_dir=$(dirname "$OTHER_FILES_DIR/$relative_path")
        
        [ "$DRY_RUN" = false ] && mkdir -p "$dest_dir"
        
        dest_file="$OTHER_FILES_DIR/$relative_path"
        
        if [ "$DRY_RUN" = true ]; then
            log INFO "Se movería archivo no multimedia (manteniendo estructura): $file -> $dest_file"
        else
            if mv "$file" "$dest_file" 2>/dev/null; then
                log INFO "Movido archivo no multimedia (manteniendo estructura): $file -> $dest_file"
            else
                log ERROR "Error moviendo archivo no multimedia: $file"
                ERROR_COUNT=$((ERROR_COUNT+1))
            fi
        fi
        MOVED_COUNT=$((MOVED_COUNT+1))
        return 0
    fi
    
    local file_date year month year_dir month_dir
    file_date=$(get_file_date "$file")
    is_date_in_range "$file_date" || return 0
    year=$(date -d "$file_date" +%Y 2>/dev/null || stat -c %y "$file" | cut -d'-' -f1)
    month=$(date -d "$file_date" +%m 2>/dev/null || stat -c %y "$file" | cut -d'-' -f2)
    year_dir="$DEST_DIR/$year"; month_dir="$year_dir/$year-$month"; dest_file="$month_dir/$filename"
    [ "$DRY_RUN" = false ] && mkdir -p "$month_dir"

    # Ya está en ubicación correcta
    if [ "$file" = "$dest_file" ]; then
        log INFO "Archivo ya está en la ubicación correcta: $filename"
        SAME_COUNT=$((SAME_COUNT+1)); return 0
    fi

    # Existe en destino → comprobar duplicado o conflicto
    if [ -f "$dest_file" ]; then
        local src_size=$(stat -c %s "$file")
        local dst_size=$(stat -c %s "$dest_file")
        
        if [ "$src_size" -eq "$dst_size" ]; then
            # Duplicado exacto por tamaño: eliminar el de origen
            log INFO "Duplicado por tamaño detectado. Eliminando archivo de origen: $file"
            if [ "$DRY_RUN" = false ]; then
                rm "$file"
            fi
            DUPLICATE_COUNT=$((DUPLICATE_COUNT+1))
            return 0 # Finaliza el procesamiento de este archivo
        else
            # Conflicto: el archivo menor se mueve al directorio de conflictos
            local conflict_year_dir="$CONFLICT_DIR/$year"
            local conflict_month_dir="$conflict_year_dir/$year-$month"
            [ "$DRY_RUN" = false ] && mkdir -p "$conflict_month_dir"
            
            if [ "$src_size" -gt "$dst_size" ]; then
                # El archivo fuente es mayor → mover el existente a conflictos
                local conflict_name=$(generate_conflict_name "$conflict_month_dir" "$filename")
                local conflict_dest="$conflict_month_dir/$conflict_name"
                log WARNING "Conflicto: archivo fuente mayor (${src_size} vs ${dst_size} bytes). Moviendo existente a conflictos: $conflict_name"
                
                if [ "$DRY_RUN" = false ]; then
                    if ! mv "$dest_file" "$conflict_dest" 2>/dev/null; then
                        log ERROR "Error moviendo archivo existente a conflictos: $filename"
                        ERROR_COUNT=$((ERROR_COUNT+1)); return 1
                    fi
                fi
                # dest_file mantiene el nombre original para el archivo fuente
            else
                # El archivo fuente es menor → mover el fuente a conflictos
                local conflict_name=$(generate_conflict_name "$conflict_month_dir" "$filename")
                dest_file="$conflict_month_dir/$conflict_name"
                log WARNING "Conflicto: archivo fuente menor (${src_size} vs ${dst_size} bytes). Moviendo a conflictos: $conflict_name"
            fi
            CONFLICT_COUNT=$((CONFLICT_COUNT+1))
        fi
    fi

    if [ "$DRY_RUN" = true ]; then
        local dest_filename=$(basename "$dest_file")
        local dest_path="$year/$year-$month/$dest_filename"
        log INFO "Se movería: $filename -> $dest_path"
        MOVED_COUNT=$((MOVED_COUNT+1))
    else
        if mv "$file" "$dest_file" 2>/dev/null; then
            local dest_filename=$(basename "$dest_file")
            local dest_path="$year/$year-$month/$dest_filename"
            log INFO "Movido: $filename -> $dest_path"
            MOVED_COUNT=$((MOVED_COUNT+1))
        else
            log ERROR "Error moviendo archivo: $filename"
            ERROR_COUNT=$((ERROR_COUNT+1))
        fi
    fi
}

process_directory() {
    local dir="$1"
    for entry in "$dir"/*; do
        [ -e "$entry" ] || continue
        if [ -f "$entry" ]; then process_file "$entry"
        elif [ -d "$entry" ]; then
            case $(basename "$entry") in @eaDir|"#recycle"|@tmp) continue;; esac
            process_directory "$entry"
        fi
    done
}

cleanup_empty_dirs() {
    local base_dir="$1" removed=1 pass=1 total_removed=0
    [ "$DRY_RUN" = true ] && { log INFO "Se limpiarían directorios vacíos"; return; }
    while [ $removed -gt 0 ]; do
        removed=0
        while IFS= read -r -d $'\0' d; do
            [ "$d" != "$base_dir" ] && [ -z "$(ls -A "$d" 2>/dev/null)" ] && rmdir "$d" 2>/dev/null && { log INFO "Eliminado dir vacío: $d"; removed=$((removed+1)); }
        done < <(find "$base_dir" -mindepth 1 -type d -print0 2>/dev/null | sort -rz)
        total_removed=$((total_removed+removed)); pass=$((pass+1)); [ $pass -gt 10 ] && break
    done
    [ $total_removed -gt 0 ] && log INFO "Limpieza completada: $total_removed directorios eliminados" || log INFO "No había directorios vacíos"
}

log INFO "Iniciando procesamiento de archivos..."
process_directory "$SOURCE_DIR"
[ $PROCESSED_COUNT -gt 0 ] && cleanup_empty_dirs "$SOURCE_DIR"

log INFO "=== RESUMEN ==="
log INFO "Archivos procesados: $PROCESSED_COUNT"
[ "$DRY_RUN" = true ] && log INFO "Archivos que se moverían: $MOVED_COUNT" || log INFO "Archivos movidos: $MOVED_COUNT"
log INFO "Archivos sin cambios: $SAME_COUNT"
log INFO "Duplicados por tamaño eliminados: $DUPLICATE_COUNT"
log INFO "Conflictos resueltos por tamaño: $CONFLICT_COUNT"
log INFO "Errores: $ERROR_COUNT"

cat <<EOF

RESUMEN FINAL:
- Archivos procesados: $PROCESSED_COUNT
- Archivos movidos: $MOVED_COUNT
- Archivos sin cambios: $SAME_COUNT
- Duplicados por tamaño eliminados: $DUPLICATE_COUNT
- Conflictos resueltos por tamaño: $CONFLICT_COUNT
- Errores: $ERROR_COUNT
- Log: $LOG_FILE
EOF
