#!/bin/bash

# Script para descargar macOS Sonoma
# Este script descarga el instalador de macOS Sonoma desde Apple

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Descargador de macOS Sonoma ===${NC}\n"

# Verificar si ya existe el instalador
INSTALLER_PATH="/Applications/Install macOS Sonoma.app"
if [ -d "$INSTALLER_PATH" ]; then
    echo -e "${GREEN}✓ El instalador de macOS Sonoma ya existe en:${NC}"
    echo "  $INSTALLER_PATH"
    echo ""
    read -p "¿Deseas descargarlo de nuevo? (si/no): " respuesta
    if [ "$respuesta" != "si" ]; then
        echo "Operación cancelada. Usando el instalador existente."
        exit 0
    fi
    echo -e "${YELLOW}Eliminando instalador existente...${NC}"
    sudo rm -rf "$INSTALLER_PATH"
fi

echo -e "${YELLOW}Buscando versiones disponibles de macOS Sonoma...${NC}"
echo ""

# Listar instaladores disponibles
INSTALLERS=$(softwareupdate --list-full-installers 2>/dev/null | grep -i "Sonoma" || echo "")

if [ -z "$INSTALLERS" ]; then
    echo -e "${RED}No se encontraron instaladores de Sonoma disponibles${NC}"
    echo ""
    echo -e "${YELLOW}Intentando método alternativo...${NC}"
    echo ""
    
    # Método alternativo: intentar descargar directamente
    echo -e "${BLUE}Descargando macOS Sonoma (esto puede tardar mucho tiempo)...${NC}"
    echo -e "${YELLOW}Nota: El archivo es grande (~12-15 GB), asegúrate de tener espacio y buena conexión${NC}"
    echo ""
    
    # Intentar descargar la última versión de Sonoma
    if softwareupdate --fetch-full-installer --full-installer-version 14 2>/dev/null; then
        echo -e "${GREEN}✓ Descarga completada${NC}"
    else
        echo -e "${RED}✗ Error al descargar usando el método automático${NC}"
        echo ""
        echo -e "${YELLOW}Opciones alternativas:${NC}"
        echo "1. Descarga manualmente desde la App Store:"
        echo "   - Abre la App Store"
        echo "   - Busca 'macOS Sonoma'"
        echo "   - Haz clic en 'Obtener' o 'Descargar'"
        echo ""
        echo "2. O usa este enlace directo (si está disponible):"
        echo "   https://apps.apple.com/app/macos-sonoma/id6450717509"
        echo ""
        echo "3. Verifica que tu Mac sea compatible con macOS Sonoma"
        exit 1
    fi
else
    echo -e "${GREEN}Versiones de Sonoma disponibles:${NC}"
    echo "$INSTALLERS" | head -10
    echo ""
    
    # Obtener la última versión
    LATEST_VERSION=$(echo "$INSTALLERS" | head -1 | awk '{print $2}')
    
    if [ -z "$LATEST_VERSION" ]; then
        echo -e "${YELLOW}No se pudo determinar la versión. Descargando la última disponible...${NC}"
        LATEST_VERSION="14"
    else
        echo -e "${BLUE}Descargando versión: $LATEST_VERSION${NC}"
    fi
    
    echo ""
    echo -e "${YELLOW}⚠️  ADVERTENCIA:${NC}"
    echo "Esta descarga puede ser muy grande (~12-15 GB)"
    echo "Asegúrate de tener:"
    echo "  - Suficiente espacio en disco"
    echo "  - Una buena conexión a Internet"
    echo "  - Tiempo suficiente (puede tardar 30-60 minutos o más)"
    echo ""
    read -p "¿Continuar con la descarga? (si/no): " confirmacion
    
    if [ "$confirmacion" != "si" ]; then
        echo "Descarga cancelada"
        exit 0
    fi
    
    echo ""
    echo -e "${BLUE}Iniciando descarga...${NC}"
    echo "Por favor, espera. Esto puede tardar mucho tiempo."
    echo ""
    
    # Descargar el instalador
    if softwareupdate --fetch-full-installer --full-installer-version "$LATEST_VERSION"; then
        echo ""
        echo -e "${GREEN}✓ ¡Descarga completada exitosamente!${NC}"
    else
        echo ""
        echo -e "${RED}✗ Error durante la descarga${NC}"
        echo ""
        echo "Intenta:"
        echo "  1. Verificar tu conexión a Internet"
        echo "  2. Asegurarte de tener suficiente espacio en disco"
        echo "  3. Descargar manualmente desde la App Store"
        exit 1
    fi
fi

# Verificar que el instalador se descargó correctamente
if [ -d "$INSTALLER_PATH" ]; then
    echo ""
    echo -e "${GREEN}✓ Instalador verificado en: $INSTALLER_PATH${NC}"
    echo ""
    echo "Ahora puedes crear la USB de instalación ejecutando:"
    echo "  ./crear_usb_sonoma.sh /Volumes/NombreDeTuUSB"
else
    echo ""
    echo -e "${YELLOW}⚠️  El instalador no se encontró en la ubicación esperada${NC}"
    echo "Busca 'Install macOS Sonoma.app' en la carpeta Aplicaciones"
fi
