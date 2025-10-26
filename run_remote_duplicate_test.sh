#!/bin/bash
# Ejecuta el despliegue y luego la prueba de duplicados en el NAS remoto por SSH

# Configura estos valores según tu entorno

# Configuración interactiva si no está definida

NAS_USER="${NAS_USER:-Edu}"
NAS_HOST="${NAS_HOST:-192.168.100.110}"
NAS_PASS="${NAS_PASS:-Mynas@2421}"
NAS_SCRIPT_DIR="${NAS_SCRIPT_DIR:-/volume1/media/_scripts}"
LOCAL_SCRIPT_DIR="${LOCAL_SCRIPT_DIR:-/Users/e.garcia.casas/Library/CloudStorage/OneDrive-Allianz/Code/brec-scripts}"

# Si sshpass no está instalado, mostrar advertencia
if ! command -v sshpass >/dev/null; then
	echo "Advertencia: sshpass no está instalado. Instálalo para conexión automática con password."
	echo "Puedes instalarlo con: brew install hudochenkov/sshpass/sshpass"
fi

# 1. Ejecuta el despliegue local (traspasa los scripts al NAS)
echo "Copiando duplicate_cleaner.sh al NAS..."
scp "$LOCAL_SCRIPT_DIR/duplicate_cleaner.sh" "$NAS_USER@$NAS_HOST:$NAS_SCRIPT_DIR/duplicate_cleaner.sh"

echo "Ejecutando duplicate_cleaner.sh en el NAS..."
if command -v sshpass >/dev/null; then
	sshpass -p "$NAS_PASS" ssh "$NAS_USER@$NAS_HOST" "bash $NAS_SCRIPT_DIR/duplicate_cleaner.sh /volume1/photo/2003/2003-09 /volume1/photo/2013/2013-01"
else
	ssh "$NAS_USER@$NAS_HOST" "bash $NAS_SCRIPT_DIR/duplicate_cleaner.sh /volume1/photo/2003/2003-09 /volume1/photo/2013/2013-01"
fi
