#!/bin/bash
# Script para crear un bundle .app de MacRufus

APP_NAME="MacRufus"
APP_DIR="${APP_NAME}.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

# Directorio base
BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "Creando aplicación ${APP_NAME}..."

# Crear estructura de directorios
mkdir -p "${MACOS_DIR}"
mkdir -p "${RESOURCES_DIR}"

# Crear Info.plist
cat > "${CONTENTS_DIR}/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>MacRufus</string>
    <key>CFBundleIdentifier</key>
    <string>com.macrufus.app</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSRequiresAquaSystemAppearance</key>
    <false/>
</dict>
</plist>
EOF

# Crear script launcher
cat > "${MACOS_DIR}/MacRufus" << 'LAUNCHER'
#!/bin/bash
# Launcher para MacRufus

# Obtener el directorio de la aplicación
APP_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$APP_DIR"

# Ejecutar MacRufus.py
exec python3 "${APP_DIR}/MacRufus.py"
LAUNCHER

chmod +x "${MACOS_DIR}/MacRufus"

# Copiar archivos necesarios a Resources
echo "Copiando archivos..."
cp -R "${BASE_DIR}/gibMacOS" "${RESOURCES_DIR}/" 2>/dev/null || true
cp "${BASE_DIR}/MacRufus.py" "${RESOURCES_DIR}/" 2>/dev/null || true

# Actualizar el launcher para usar Resources
cat > "${MACOS_DIR}/MacRufus" << 'LAUNCHER'
#!/bin/bash
# Launcher para MacRufus

# Obtener el directorio de la aplicación
APP_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
RESOURCES_DIR="${APP_DIR}/Contents/Resources"

# Cambiar al directorio de recursos
cd "$RESOURCES_DIR"

# Ejecutar MacRufus.py
exec python3 "${RESOURCES_DIR}/MacRufus.py"
LAUNCHER

chmod +x "${MACOS_DIR}/MacRufus"

echo "✓ Aplicación creada: ${APP_DIR}"
echo ""
echo "Puedes mover ${APP_DIR} a /Applications o ejecutarlo desde aquí."
echo ""
echo "Para ejecutar:"
echo "  open ${APP_DIR}"
