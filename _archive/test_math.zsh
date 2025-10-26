#!/usr/bin/env zsh

# Test simple para verificar operaciones aritméticas
setopt SH_WORD_SPLIT
set -euo pipefail

echo "Probando operaciones básicas..."

total_files=0
count=$(find ./test_photos -type f 2>/dev/null | wc -l | tr -d ' ')

echo "Conteo: [$count]"
echo "Tipo de dato: $(type $count)"

# Probar operación aritmética
echo "Antes de suma: total_files=$total_files"
((total_files += count))
echo "Después de suma: total_files=$total_files"

echo "Test completado exitosamente"
