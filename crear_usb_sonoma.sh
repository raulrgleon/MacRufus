#!/bin/bash

# Script para crear USB de instalación de macOS Sonoma
# Uso: ./crear_usb_sonoma.sh /Volumes/NombreUSB

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Creador de USB de Instalación macOS Sonoma ===${NC}\n"

# Verificar que se proporcionó el nombre del volumen USB
if [ -z "$1" ]; then
    echo -e "${RED}Error: Debes proporcionar el nombre del volumen USB${NC}"
    echo "Uso: $0 /Volumes/NombreUSB"
    echo ""
    echo "Para ver los volúmenes disponibles, ejecuta:"
    echo "  diskutil list"
    exit 1
fi

USB_VOLUME="$1"

# Verificar que el volumen existe
if [ ! -d "$USB_VOLUME" ]; then
    echo -e "${RED}Error: El volumen '$USB_VOLUME' no existe${NC}"
    echo "Verifica que la USB esté conectada y montada"
    exit 1
fi

# Buscar el instalador de macOS Sonoma
INSTALLER_PATH=""
POSSIBLE_PATHS=(
    "/Applications/Install macOS Sonoma.app"
    "/Applications/Install macOS Sonoma Beta.app"
    "/System/Applications/Install macOS Sonoma.app"
    "$(find ~/Downloads -name '*Sonoma*.app' -type d 2>/dev/null | head -1)"
    "$(find ~/Desktop -name '*Sonoma*.app' -type d 2>/dev/null | head -1)"
)

echo -e "${YELLOW}Buscando instalador de macOS Sonoma...${NC}"
for path in "${POSSIBLE_PATHS[@]}"; do
    if [ -d "$path" ]; then
        INSTALLER_PATH="$path"
        echo -e "${GREEN}✓ Instalador encontrado en: $INSTALLER_PATH${NC}"
        break
    fi
done

if [ -z "$INSTALLER_PATH" ]; then
    echo -e "${RED}Error: No se encontró el instalador de macOS Sonoma${NC}"
    echo ""
    echo "Para descargarlo:"
    echo "  1. Abre la App Store"
    echo "  2. Busca 'macOS Sonoma'"
    echo "  3. Haz clic en 'Obtener' o 'Descargar'"
    echo "  4. Espera a que se descargue (aparecerá en Aplicaciones)"
    exit 1
fi

# Verificar que createinstallmedia existe
CREATEINSTALLMEDIA="$INSTALLER_PATH/Contents/Resources/createinstallmedia"
if [ ! -f "$CREATEINSTALLMEDIA" ]; then
    echo -e "${RED}Error: No se encontró createinstallmedia en el instalador${NC}"
    exit 1
fi

# Advertencia
echo ""
echo -e "${YELLOW}⚠️  ADVERTENCIA:${NC}"
echo "Este proceso borrará TODO el contenido de: $USB_VOLUME"
echo ""
read -p "¿Estás seguro de continuar? (escribe 'si' para confirmar): " confirmacion

if [ "$confirmacion" != "si" ]; then
    echo "Operación cancelada"
    exit 0
fi

# Verificar que el volumen está montado
echo ""
echo -e "${YELLOW}Verificando que el volumen está montado...${NC}"
if [ ! -d "$USB_VOLUME" ]; then
    echo -e "${YELLOW}El volumen no está montado. Intentando montarlo...${NC}"
    # Obtener el identificador del disco para montarlo
    DISK_ID=$(diskutil list | grep -B 5 "$(basename "$USB_VOLUME")" | grep "external" | awk '{print $NF}' | head -1)
    if [ -n "$DISK_ID" ]; then
        # Buscar la partición correcta
        PARTITION=$(diskutil list "$DISK_ID" | grep -i "$(basename "$USB_VOLUME")" | awk '{print $NF}' | head -1)
        if [ -n "$PARTITION" ]; then
            diskutil mount "$PARTITION"
            sleep 2
        fi
    fi
    
    # Verificar nuevamente
    if [ ! -d "$USB_VOLUME" ]; then
        echo -e "${RED}Error: No se pudo montar el volumen${NC}"
        echo "Verifica que la USB esté conectada correctamente"
        exit 1
    fi
fi

echo -e "${GREEN}✓ Volumen verificado: $USB_VOLUME${NC}"

# Obtener el identificador del disco (solo para información)
DISK_ID=$(diskutil info "$USB_VOLUME" | grep "Device Identifier" | awk '{print $3}' | sed 's/s[0-9]*$//')
if [ -n "$DISK_ID" ]; then
    echo "Disco identificado: $DISK_ID"
fi

# Crear la USB de instalación
# Nota: createinstallmedia desmontará el volumen automáticamente si es necesario
echo ""
echo -e "${GREEN}Creando USB de instalación...${NC}"
echo "Esto puede tardar varios minutos (15-30 minutos). Por favor, espera..."
echo "Nota: El volumen será desmontado automáticamente durante el proceso"
echo ""

sudo "$CREATEINSTALLMEDIA" \
    --volume "$USB_VOLUME" \
    --nointeraction

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✓ ¡USB de instalación creada exitosamente!${NC}"
    echo ""
    echo "Ahora puedes usar esta USB para instalar macOS Sonoma en otra Mac:"
    echo "  1. Conecta la USB a la Mac objetivo"
    echo "  2. Enciende la Mac manteniendo presionada la tecla Option (⌥)"
    echo "  3. Selecciona la USB como dispositivo de arranque"
    echo "  4. Sigue las instrucciones del instalador"
else
    echo ""
    echo -e "${RED}✗ Error al crear la USB de instalación${NC}"
    exit 1
fi
