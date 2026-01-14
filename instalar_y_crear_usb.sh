#!/bin/bash

# Script completo: Instala el paquete de Sonoma y crea la USB de instalación
# Uso: ./instalar_y_crear_usb.sh /Volumes/NombreUSB

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Instalador de macOS Sonoma y Creador de USB ===${NC}\n"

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

# Buscar el paquete InstallAssistant.pkg
PKG_PATH=""
POSSIBLE_PKG_PATHS=(
    "/Users/raul/Downloads/install/089-71265 - 14.8.3 macOS Sonoma (23J220)/InstallAssistant.pkg"
    "$(find ~/Downloads -name 'InstallAssistant.pkg' -type f 2>/dev/null | head -1)"
    "$(find ~/Desktop -name 'InstallAssistant.pkg' -type f 2>/dev/null | head -1)"
    "$(find /Users/raul -name 'InstallAssistant.pkg' -type f 2>/dev/null | head -1)"
)

echo -e "${YELLOW}Buscando paquete InstallAssistant.pkg...${NC}"
for path in "${POSSIBLE_PKG_PATHS[@]}"; do
    if [ -n "$path" ] && [ -f "$path" ]; then
        PKG_PATH="$path"
        echo -e "${GREEN}✓ Paquete encontrado en: $PKG_PATH${NC}"
        break
    fi
done

if [ -z "$PKG_PATH" ]; then
    echo -e "${RED}Error: No se encontró InstallAssistant.pkg${NC}"
    echo ""
    echo "Busca manualmente el archivo InstallAssistant.pkg y ejecuta:"
    echo "  sudo installer -pkg /ruta/al/InstallAssistant.pkg -target /"
    exit 1
fi

# Verificar si el instalador ya está instalado
INSTALLER_PATH="/Applications/Install macOS Sonoma.app"
if [ -d "$INSTALLER_PATH" ]; then
    echo -e "${GREEN}✓ El instalador ya está instalado en: $INSTALLER_PATH${NC}"
    echo ""
    read -p "¿Deseas reinstalarlo? (si/no): " reinstalar
    if [ "$reinstalar" = "si" ]; then
        echo -e "${YELLOW}Eliminando instalador existente...${NC}"
        sudo rm -rf "$INSTALLER_PATH"
    else
        echo "Usando el instalador existente."
        SKIP_INSTALL=true
    fi
fi

# Instalar el paquete si es necesario
if [ "$SKIP_INSTALL" != "true" ]; then
    echo ""
    echo -e "${YELLOW}Instalando paquete InstallAssistant.pkg...${NC}"
    echo "Esto creará el instalador en /Applications"
    echo "Se te pedirá tu contraseña de administrador"
    echo ""
    
    if sudo installer -pkg "$PKG_PATH" -target /; then
        echo -e "${GREEN}✓ Paquete instalado exitosamente${NC}"
    else
        echo -e "${RED}✗ Error al instalar el paquete${NC}"
        exit 1
    fi
    
    # Esperar un momento para que se cree el instalador
    echo ""
    echo -e "${YELLOW}Esperando a que se cree el instalador...${NC}"
    sleep 3
    
    # Verificar que el instalador se creó
    if [ ! -d "$INSTALLER_PATH" ]; then
        echo -e "${YELLOW}El instalador no aparece aún. Buscando en otras ubicaciones...${NC}"
        sleep 5
        
        # Buscar en otras ubicaciones posibles
        ALTERNATIVE_PATHS=(
            "/Applications/Install macOS Sonoma.app"
            "$(find /Applications -name '*Sonoma*.app' -type d 2>/dev/null | head -1)"
        )
        
        for alt_path in "${ALTERNATIVE_PATHS[@]}"; do
            if [ -n "$alt_path" ] && [ -d "$alt_path" ]; then
                INSTALLER_PATH="$alt_path"
                break
            fi
        done
    fi
fi

# Verificar que el instalador existe
if [ ! -d "$INSTALLER_PATH" ]; then
    echo -e "${RED}Error: El instalador no se encontró después de la instalación${NC}"
    echo ""
    echo "Intenta buscar manualmente:"
    echo "  find /Applications -name '*Sonoma*.app'"
    exit 1
fi

echo -e "${GREEN}✓ Instalador verificado en: $INSTALLER_PATH${NC}"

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
