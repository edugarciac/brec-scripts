#!/bin/bash

# ==============================================================================
# deploy_scripts.sh
#
# Despliega múltiples scripts (.sh) desde el directorio local al NAS Synology.
# Diseñado para ser robusto, con detección automática del NAS, backups y
# un reporte detallado.
#
# Autor: Generado por IA para Edu
# Versión: 1.0
# ==============================================================================

set -euo pipefail

# --- Configuración ---
SCRIPT_NAME=$(basename "$0")
# Detecta todos los scripts .sh en el directorio, excluyendo a sí mismo.
SOURCE_SCRIPTS=()
for f in *.sh; do
    # Excluir scripts de despliegue
    if [[ "$f" != deploy_*.sh ]]; then
        SOURCE_SCRIPTS+=("$f")
    fi
done

# Rutas de destino posibles en el NAS
NAS_PATHS=(
    "/volume1/media/_scripts/_backup"
    "/Volumes/media/_scripts/_backup"
)
TARGET_DIR="" # Se detectará automáticamente

# Opciones de ejecución
FORCE=false
CREATE_BACKUP=true
VERBOSE=false

# Colores para la salida
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# --- Funciones ---

show_help() {
    cat << EOF
Uso: $SCRIPT_NAME [OPCIONES]

DESCRIPCIÓN:
    Despliega todos los scripts .sh relevantes desde el directorio actual
    a la carpeta de scripts del NAS Synology (/volume1/media/_scripts).

    Scripts a desplegar:
$(printf "    - %s\n" "${SOURCE_SCRIPTS[@]}")

OPCIONES:
    -f, --force        Sobrescribe los scripts en el NAS sin preguntar.
    -b, --no-backup    No crea un backup de los scripts existentes en el NAS.
    -v, --verbose      Habilita la salida detallada para depuración.
    -h, --help         Muestra este menú de ayuda.
    --target-dir DIR   Permite especificar una ruta de destino manual.

PROCESO:
    1. Detecta la ruta accesible del NAS.
    2. Verifica que todos los scripts fuente existan.
    3. Para cada script, comprueba si ya existe en el destino.
    4. Si existe, crea un backup con timestamp (a menos que se use --no-backup).
    5. Copia la nueva versión del script al NAS.
    6. Establece los permisos de ejecución (+x).
EOF
}

log() {
    local level="$1"
    shift
    local message="$*"
    
    case "$level" in
        "ERROR") echo -e "${RED}[ERROR]${NC} $message" >&2 ;;
        "WARN")  echo -e "${YELLOW}[WARN]${NC} $message" ;;
        "INFO")  echo -e "${GREEN}[INFO]${NC} $message" ;;
        "DEBUG") [[ "$VERBOSE" == true ]] && echo -e "${BLUE}[DEBUG]${NC} $message" ;;
        *)       echo -e "${BLUE}[$level]${NC} $message" ;;
    esac
}

detect_nas_path() {
    log "INFO" "Buscando una ruta accesible al NAS..."
    for path in "${NAS_PATHS[@]}"; do
        log "DEBUG" "Probando ruta: $path"
        if [[ -d "$path" ]] && [[ -w "$path" ]]; then
            TARGET_DIR="$path"
            log "INFO" "NAS encontrado en: $TARGET_DIR"
            return 0
        fi
    done

    log "ERROR" "No se pudo encontrar o acceder a ninguna de las rutas del NAS."
    log "ERROR" "Rutas probadas: ${NAS_PATHS[*]}"
    log "ERROR" "Asegúrate de que el NAS está montado y tienes permisos de escritura."
    return 1
}

check_source_files() {
    log "INFO" "Verificando que todos los scripts de origen existan..."
    local all_found=true
    for script in "${SOURCE_SCRIPTS[@]}"; do
        if [[ ! -f "$script" ]]; then
            log "ERROR" "El script de origen no se encuentra: $script"
            all_found=false
        else
            log "DEBUG" "Encontrado: $script"
        fi
    done

    if [[ "$all_found" == false ]]; then
        log "ERROR" "Faltan archivos de origen. Abortando despliegue."
        return 1
    fi
    log "INFO" "Todos los scripts de origen han sido verificados."
    return 0
}

deploy_single_script() {
    local script_name="$1"
    local source_path="./$script_name"
    local target_path="$TARGET_DIR/$script_name"

    log "INFO" "Procesando despliegue de: $script_name"

    # Si el archivo ya existe en el NAS, gestionar backup y confirmación
    if [[ -f "$target_path" ]]; then
        if [[ "$FORCE" == false ]]; then
            read -p "¿El script '$script_name' ya existe en el NAS. Desea sobrescribirlo? (s/N): " -r response
            if [[ ! "$response" =~ ^[sS]$ ]]; then
                log "WARN" "Despliegue de '$script_name' omitido por el usuario."
                return 0 # Omitir este script y continuar con el siguiente
            fi
        fi

        # Crear backup
        if [[ "$CREATE_BACKUP" == true ]]; then
            local backup_path="${target_path}.backup.$(date +%Y%m%d_%H%M%S)"
            log "DEBUG" "Creando backup de '$target_path' en '$backup_path'"
            if ! cp "$target_path" "$backup_path"; then
                log "ERROR" "No se pudo crear el backup para '$script_name'. Omitiendo."
                return 1
            fi
        fi
    fi

    # Copiar el script y establecer permisos
    log "DEBUG" "Copiando '$source_path' a '$target_path'"
    if ! cp "$source_path" "$target_path"; then
        log "ERROR" "No se pudo copiar '$script_name' al NAS."
        return 1
    fi

    if ! chmod +x "$target_path"; then
        log "WARN" "No se pudieron establecer los permisos de ejecución para '$script_name'."
    fi

    log "INFO" "Despliegue de '$script_name' completado."
    return 0
}

main() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -f|--force) FORCE=true; shift ;;
            -b|--no-backup) CREATE_BACKUP=false; shift ;;
            -v|--verbose) VERBOSE=true; shift ;;
            -h|--help) show_help; exit 0 ;;
            --target-dir) TARGET_DIR="$2"; shift 2 ;;
            *) log "ERROR" "Opción desconocida: $1"; show_help; exit 1 ;;
        esac
    done

    echo -e "${BLUE}--- INICIANDO DESPLIEGUE DE SCRIPTS AL NAS ---${NC}"
    
    # 1. Detectar NAS
    if [[ -z "$TARGET_DIR" ]]; then
        detect_nas_path || exit 1
    fi

    # 2. Verificar archivos locales
    check_source_files || exit 1

    # 3. Desplegar cada script
    local deployed_scripts=()
    local failed_scripts=()
    for script in "${SOURCE_SCRIPTS[@]}"; do
        if deploy_single_script "$script"; then
            deployed_scripts+=("$script")
        else
            failed_scripts+=("$script")
        fi
        echo # Línea en blanco para separar la salida de cada script
    done

    # 4. Mostrar resumen final
    echo -e "${BLUE}--- RESUMEN DEL DESPLIEGUE ---${NC}"
    log "INFO" "Destino del despliegue: $TARGET_DIR"
    
    if (( ${#deployed_scripts[@]} > 0 )); then
        log "INFO" "Scripts desplegados exitosamente:"
        printf "  - %s\n" "${deployed_scripts[@]}" | sed 's/^/  /'
    fi

    if (( ${#failed_scripts[@]} > 0 )); then
        log "ERROR" "Scripts que fallaron al desplegar:"
        printf "  - %s\n" "${failed_scripts[@]}" | sed 's/^/  /'
        echo -e "\n${RED}El despliegue finalizó con errores.${NC}"
        exit 1
    fi

    echo -e "\n${GREEN}¡Despliegue completado exitosamente!${NC}"
}

# --- Punto de Entrada ---
trap 'log "WARN" "Script interrumpido."; exit 130' INT TERM
main "$@"