# Scripts para Manejo de Duplicados en NAS Synology

## Descripción General

Este conjunto de scripts está diseñado para ejecutarse **únicamente en el NAS Synology** y permite detectar, reportar y gestionar archivos duplicados de manera segura.

## Scripts Incluidos

### 1. `duplicate_cleaner.sh`
**Propósito**: Script principal para detectar y gestionar archivos duplicados
**Características**:
- Detección de duplicados usando hash MD5
- Modo dry-run (sin cambios reales) por defecto
- Backup automático de duplicados encontrados
- Generación de reportes detallados
- Logging completo con rotación automática
- **ELIMINACIÓN DE DUPLICADOS DESHABILITADA** por seguridad

**Ubicación en NAS**: `/volume1/media/_scripts/duplicate_cleaner.sh`

### 2. `run_duplicate_test.sh`
**Propósito**: Script de prueba para ejecutar duplicate_cleaner.sh con configuraciones predefinidas
**Características**:
- Directorios de prueba predefinidos
- Validación de prerequisites
- Ejecución en modo dry-run por defecto
- Logging detallado del proceso

**Ubicación en NAS**: `/volume1/media/_scripts/run_duplicate_test.sh`

### 3. `deploy_duplicate_cleaner.sh`
**Propósito**: Script de despliegue automático para copiar scripts al NAS
**Características**:
- Detección automática de rutas del NAS
- Backup automático de versiones existentes
- Verificación de conectividad
- Despliegue de múltiples scripts simultáneamente

## Uso en el NAS

### Despliegue Inicial
```bash
# Desde el directorio local donde están los scripts
./deploy_duplicate_cleaner.sh --verbose
```

### Ejecución de Pruebas
```bash
# En el NAS, ejecutar pruebas
bash /volume1/media/_scripts/run_duplicate_test.sh
```

### Análisis de Directorios Específicos
```bash
# En el NAS, analizar directorios específicos
bash /volume1/media/_scripts/duplicate_cleaner.sh --dry-run --verbose /volume1/photo/2020 /volume1/photo/2021
```

## Estructura de Directorios en el NAS

```
/volume1/media/_scripts/
├── duplicate_cleaner.sh          # Script principal
├── run_duplicate_test.sh          # Script de pruebas
├── logs/                          # Directorio de logs
│   ├── duplicate_cleaner_*.log    # Logs de ejecución
│   └── duplicate_report_*.txt     # Reportes de duplicados
└── ...

/volume1/Backup/_photo_duplicates/ # Directorio para duplicados movidos
├── 2020/                          # Estructura preservada
│   └── 2020-01/
└── 2021/
    └── 2021-05/
```

## Características de Seguridad

1. **Modo Dry-Run por Defecto**: No realiza cambios reales sin confirmación explícita
2. **Sin Eliminación**: Las opciones de eliminación han sido removidas completamente
3. **Backup Automático**: Los duplicados se mueven a carpeta de backup preservando estructura
4. **Logging Completo**: Todas las operaciones se registran con timestamps
5. **Validación de Prerequisites**: Verificación de comandos y permisos antes de ejecutar

## Comandos Útiles en el NAS

### Ver logs recientes
```bash
tail -f /volume1/media/_scripts/logs/duplicate_cleaner_*.log
```

### Ver reporte de último análisis
```bash
cat /volume1/media/_scripts/logs/duplicate_report_*.txt | tail -1
```

### Verificar espacio usado por duplicados
```bash
du -sh /volume1/Backup/_photo_duplicates/
```

## Directorios de Prueba Predefinidos

El script `run_duplicate_test.sh` utiliza estos directorios por defecto:
- `/volume1/photo/2003/2003-09`
- `/volume1/photo/2016/2016-05`
- `/volume1/photo/2013/2013-01`

## Notas Importantes

- **Solo para NAS Synology**: Estos scripts están optimizados para el entorno bash del NAS
- **Requiere bash 4+**: Para soporte de arrays asociativos
- **Comandos requeridos**: find, md5sum, stat, realpath, numfmt
- **Permisos**: Los scripts deben tener permisos de ejecución (+x)
- **Red**: El NAS debe estar accesible en la red para el despliegue

## Mantenimiento

### Rotación de Logs
Los logs se rotan automáticamente manteniendo solo los 10 archivos más recientes.

### Limpieza de Backups
Revisar periódicamente `/volume1/Backup/_photo_duplicates/` y eliminar archivos confirmados como duplicados.

### Actualización de Scripts
Para actualizar, simplemente ejecutar el script de despliegue nuevamente desde el directorio local.
