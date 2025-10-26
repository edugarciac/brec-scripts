#!/bin/bash

# Script para copiar importar_media.sh al directorio de scripts del NAS
# Autor: Script generado automáticamente
# Versión: 1.0

set -euo pipefail

# Configuración
SCRIPT_NAME=$(basename "$0")
SOURCE_SCRIPT="importar_media.sh"
SOURCE_PATH=""  # Se establecerá en check_source_file
# Opciones de rutas para el NAS (el script intentará cada una)
NAS_PATHS=(
    "/Volumes/media/_scripts"                    # Punto de montaje típico en macOS
    "//BREC-NAS/media/_scripts"                  # Ruta SMB/CIFS original
    "smb://BREC-NAS/media/_scripts"             # Ruta SMB explícita
    "/volume1/media/_scripts"                    # Ruta local del NAS (si está montado)
)
TARGET_DIR=""  # Se establecerá dinámicamente
BACKUP_SUFFIX=".backup.$(date +%Y%m%d_%H%M%S)"

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para mostrar ayuda
show_help() {
    cat << EOF
Uso: $SCRIPT_NAME [OPCIONES]

DESCRIPCIÓN:
    Copia el script importar_media.sh al directorio de scripts del NAS.
    Detecta automáticamente la ruta accesible del NAS en la red local.
    Crea un backup del archivo existente si ya existe en el destino.

OPCIONES:
    -f, --force        Sobrescribir sin preguntar si el archivo ya existe
    -b, --no-backup    No crear backup del archivo existente
    -v, --verbose      Modo verboso - muestra información detallada
    -h, --help         Muestra esta ayuda
    --target-dir DIR   Directorio destino personalizado (por defecto: auto-detectar)
    --nas-ip IP        IP del NAS para conexión directa (ej: 192.168.1.100)

EJEMPLOS:
    $SCRIPT_NAME                    # Copia con confirmación
    $SCRIPT_NAME --force            # Copia sin preguntar
    $SCRIPT_NAME --no-backup -f     # Sobrescribe sin backup
    $SCRIPT_NAME --verbose          # Copia con información detallada
    $SCRIPT_NAME --nas-ip 192.168.1.100  # Usa IP específica

NOTAS:
    - Detecta automáticamente la ruta del NAS montado en el sistema
    - Verifica que el script fuente existe antes de copiar
    - Crea backup automático con timestamp si el archivo ya existe
    - Preserva los permisos de ejecución del script original
    - Verifica la conectividad al NAS antes de intentar la copia
    
MONTAJE DEL NAS:
    Si el NAS no está montado, puedes montarlo manualmente:
    1. Finder → Ir → Conectar al servidor
    2. Usar: smb://BREC-NAS o smb://IP_DEL_NAS
    3. O desde terminal: mount -t smbfs //usuario@IP_NAS/media /Volumes/media

EOF
}

# Función de logging con colores
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case "$level" in
        "ERROR") echo -e "${RED}[ERROR]${NC} $message" >&2 ;;
        "WARN")  echo -e "${YELLOW}[WARN]${NC} $message" ;;
        "INFO")  echo -e "${GREEN}[INFO]${NC} $message" ;;
        "DEBUG") [[ "$VERBOSE" == true ]] && echo -e "${BLUE}[DEBUG]${NC} $message" ;;
        *)       echo -e "${BLUE}[$level]${NC} $message" ;;
    esac
}

# Función para detectar la ruta correcta del NAS
detect_nas_path() {
    log "INFO" "Detectando ruta accesible del NAS..."
    
    for path in "${NAS_PATHS[@]}"; do
        log "DEBUG" "Probando ruta: $path"
        
        # Intentar acceder al directorio
        if [[ -d "$path" ]] && [[ -r "$path" ]]; then
            log "INFO" "Ruta accesible encontrada: $path"
            TARGET_DIR="$path"
            return 0
        elif mkdir -p "$path" 2>/dev/null && [[ -d "$path" ]]; then
            log "INFO" "Ruta creada y accesible: $path"
            TARGET_DIR="$path"
            return 0
        fi
    done
    
    log "ERROR" "No se pudo encontrar una ruta accesible al NAS"
    log "ERROR" "Rutas probadas:"
    printf '%s\n' "${NAS_PATHS[@]}" | sed 's/^/[ERROR]   - /'
    log "ERROR" ""
    log "ERROR" "Soluciones posibles:"
    log "ERROR" "  1. Montar el NAS manualmente:"
    log "ERROR" "     - Abrir Finder → Ir → Conectar al servidor"
    log "ERROR" "     - Usar: smb://BREC-NAS o la IP del NAS"
    log "ERROR" "  2. Usar línea de comandos:"
    log "ERROR" "     mkdir -p /Volumes/media"
    log "ERROR" "     mount -t smbfs //guest@BREC-NAS/media /Volumes/media"
    log "ERROR" "  3. Especificar ruta personalizada con --target-dir"
    return 1
}

# Función para verificar conectividad al NAS
check_nas_connectivity() {
    # Primero detectar la ruta correcta si no está establecida
    if [[ -z "$TARGET_DIR" ]]; then
        detect_nas_path || return 1
    fi
    
    log "INFO" "Verificando conectividad al NAS..."
    log "DEBUG" "Ruta objetivo: $TARGET_DIR"
    
    # Intentar crear el directorio si no existe
    if ! mkdir -p "$TARGET_DIR" 2>/dev/null; then
        log "ERROR" "No se puede acceder al directorio del NAS: $TARGET_DIR"
        log "ERROR" "Verifica que:"
        log "ERROR" "  1. El NAS está accesible en la red"
        log "ERROR" "  2. Tienes permisos de escritura en el directorio"
        log "ERROR" "  3. El recurso compartido está montado correctamente"
        log "ERROR" ""
        log "ERROR" "Para montar manualmente:"
        log "ERROR" "  Finder → Ir → Conectar al servidor → smb://BREC-NAS"
        return 1
    fi
    
    # Verificar permisos de escritura
    local test_file="$TARGET_DIR/.write_test_$$"
    if ! touch "$test_file" 2>/dev/null; then
        log "ERROR" "No tienes permisos de escritura en: $TARGET_DIR"
        return 1
    fi
    rm -f "$test_file" 2>/dev/null
    
    log "INFO" "Conectividad al NAS verificada correctamente"
    return 0
}

# Función para verificar archivo fuente
check_source_file() {
    local script_dir=$(dirname "$0")
    local source_path="$script_dir/$SOURCE_SCRIPT"
    
    log "DEBUG" "Buscando archivo fuente en: $source_path"
    
    if [[ ! -f "$source_path" ]]; then
        log "ERROR" "No se encuentra el archivo fuente: $source_path"
        log "ERROR" "Asegúrate de que $SOURCE_SCRIPT existe en el mismo directorio que este script"
        return 1
    fi
    
    if [[ ! -r "$source_path" ]]; then
        log "ERROR" "No se puede leer el archivo fuente: $source_path"
        return 1
    fi
    
    log "INFO" "Archivo fuente encontrado: $source_path"
    # Usar una variable global en lugar de echo para evitar mezclar con logs
    SOURCE_PATH="$source_path"
    return 0
}

# Función para crear backup
create_backup() {
    local target_file="$1"
    local backup_file="${target_file}${BACKUP_SUFFIX}"
    
    if [[ "$CREATE_BACKUP" == true ]]; then
        log "INFO" "Creando backup: $(basename "$backup_file")"
        if cp "$target_file" "$backup_file"; then
            log "INFO" "Backup creado exitosamente"
        else
            log "ERROR" "No se pudo crear el backup"
            return 1
        fi
    else
        log "INFO" "Omitiendo creación de backup (--no-backup especificado)"
    fi
    return 0
}

# Función para copiar el archivo
copy_script() {
    local source_path="$1"
    local target_file="$TARGET_DIR/$SOURCE_SCRIPT"
    
    log "INFO" "Copiando script al NAS..."
    log "DEBUG" "Origen: $source_path"
    log "DEBUG" "Destino: $target_file"
    
    # Verificar si el archivo ya existe
    if [[ -f "$target_file" ]]; then
        if [[ "$FORCE" == false ]]; then
            echo -e "${YELLOW}El archivo ya existe en el destino:${NC} $target_file"
            read -p "¿Desea sobrescribirlo? (s/N): " -r response
            case "$response" in
                [sS]|[sS][iI])
                    log "INFO" "Usuario confirmó sobrescritura"
                    ;;
                *)
                    log "INFO" "Operación cancelada por el usuario"
                    return 1
                    ;;
            esac
        fi
        
        # Crear backup si está habilitado
        create_backup "$target_file" || return 1
    fi
    
    # Realizar la copia
    if cp "$source_path" "$target_file"; then
        log "INFO" "Script copiado exitosamente"
        
        # Preservar permisos de ejecución
        if chmod +x "$target_file"; then
            log "DEBUG" "Permisos de ejecución establecidos"
        else
            log "WARN" "No se pudieron establecer los permisos de ejecución"
        fi
        
        # Mostrar información del archivo copiado
        local file_size=$(stat -f%z "$target_file" 2>/dev/null || stat -c%s "$target_file" 2>/dev/null || echo "unknown")
        log "INFO" "Archivo copiado: $(basename "$target_file") ($file_size bytes)"
        
        return 0
    else
        log "ERROR" "Error al copiar el archivo"
        return 1
    fi
}

# Función principal
main() {
    # Variables por defecto
    local FORCE=false
    local CREATE_BACKUP=true
    local VERBOSE=false
    
    # Parsear argumentos
    while [[ $# -gt 0 ]]; do
        case $1 in
            -f|--force)
                FORCE=true
                shift
                ;;
            -b|--no-backup)
                CREATE_BACKUP=false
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
            --target-dir)
                if [[ -n "${2:-}" ]]; then
                    TARGET_DIR="$2"
                    shift 2
                else
                    log "ERROR" "--target-dir requiere un argumento"
                    exit 1
                fi
                ;;
            --nas-ip)
                if [[ -n "${2:-}" ]]; then
                    # Agregar rutas con IP específica al inicio del array
                    NAS_PATHS=( 
                        "/Volumes/media/_scripts"
                        "smb://$2/media/_scripts"
                        "//$2/media/_scripts"
                        "${NAS_PATHS[@]}"
                    )
                    shift 2
                else
                    log "ERROR" "--nas-ip requiere un argumento"
                    exit 1
                fi
                ;;
            -*)
                log "ERROR" "Opción desconocida: $1"
                echo "Use --help para ver las opciones disponibles"
                exit 1
                ;;
            *)
                log "ERROR" "Argumento inesperado: $1"
                echo "Use --help para ver ejemplos de uso"
                exit 1
                ;;
        esac
    done
    
    echo -e "${BLUE}=== DEPLOY IMPORTAR MEDIA SCRIPT ===${NC}"
    echo "Destino: ${TARGET_DIR:-"Auto-detectar"}"
    echo "Archivo: $SOURCE_SCRIPT"
    echo "Forzar sobrescritura: $FORCE"
    echo "Crear backup: $CREATE_BACKUP"
    echo
    
    # Verificar archivo fuente
    if ! check_source_file; then
        exit 1
    fi
    
    # Verificar conectividad al NAS
    if ! check_nas_connectivity; then
        exit 1
    fi
    
    # Copiar el script usando la variable global SOURCE_PATH
    if copy_script "$SOURCE_PATH"; then
        echo
        echo -e "${GREEN}=== DESPLIEGUE COMPLETADO EXITOSAMENTE ===${NC}"
        echo "El script $SOURCE_SCRIPT ha sido copiado a:"
        echo "$TARGET_DIR/$SOURCE_SCRIPT"
        echo
        echo "Puedes ejecutar el script desde el NAS con:"
        echo "bash $TARGET_DIR/$SOURCE_SCRIPT [opciones] [directorios]"
        echo
        echo -e "${BLUE}Funcionalidad del script importar_media.sh:${NC}"
        echo "• Organiza archivos multimedia en el NAS Synology"
        echo "• Detecta duplicados por tamaño de archivo"
        echo "• Mueve archivos no multimedia a directorio separado"
        echo "• Mantiene estructura de carpetas"
        echo "• Genera logs detallados de todas las operaciones"
    else
        echo
        echo -e "${RED}=== ERROR EN EL DESPLIEGUE ===${NC}"
        echo "No se pudo completar la copia del script"
        exit 1
    fi
}

# Manejo de señales
trap 'log "WARN" "Script interrumpido por señal"; exit 130' INT TERM

# Ejecutar función principal
main "$@"
