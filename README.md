# MacRufus - Creador de USB de Instalación de macOS

**MacRufus** es una aplicación tipo Rufus para Mac que te permite crear USBs de instalación de cualquier versión de macOS de forma fácil e intuitiva.

## Características

- ✅ Lista todas las versiones de macOS disponibles
- ✅ Descarga automática de instaladores
- ✅ Selección fácil de USB
- ✅ Creación automática de USB de instalación
- ✅ Interfaz simple y clara

## Uso Rápido

### Opción 1: Aplicación Gráfica (Recomendado) 🎨

MacRufus ahora incluye una **interfaz gráfica moderna** fácil de usar:

1. **Abre MacRufus:**
   ```bash
   cd /Users/raul/Downloads/install
   python3 MacRufus.py
   ```
   O simplemente haz doble clic en `MacRufus.command`

2. **Usa la interfaz gráfica:**
   - Selecciona la versión de macOS del menú desplegable
   - Elige tu USB de la lista
   - Haz clic en "Crear USB de Instalación"
   - Confirma y espera (15-30 minutos)
   - Observa el progreso en el log en tiempo real

**Características de la GUI:**
- ✅ Interfaz moderna y fácil de usar
- ✅ Lista automática de versiones de macOS
- ✅ Detección automática de USBs
- ✅ Log en tiempo real
- ✅ Barra de progreso visual
- ✅ Descarga e instalación automática

### Opción 2: Crear Aplicación .app

Para crear una aplicación nativa de macOS:

```bash
./crear_app.sh
```

Esto creará `MacRufus.app` que puedes mover a `/Applications` y ejecutar como cualquier otra app de Mac.

### Opción 2: Scripts Individuales

Si prefieres usar los scripts individuales:

---

# Crear USB de Instalación macOS Sonoma (Método Manual)

Esta guía te ayudará a crear una memoria USB de instalación de macOS Sonoma para reinstalar otra Mac.

## Requisitos Previos

1. **Memoria USB** de al menos 12 GB (recomendado 16 GB o más)
2. **Instalador de macOS Sonoma** descargado desde la App Store
3. **Mac con macOS** (para crear la USB)

## Paso 1: Descargar macOS Sonoma

Si aún no tienes el instalador:

1. Abre la **App Store**
2. Busca "**macOS Sonoma**"
3. Haz clic en "**Obtener**" o "**Descargar**"
4. Espera a que se descargue completamente (aparecerá en la carpeta Aplicaciones)

**Nota:** El instalador se descargará como "Install macOS Sonoma.app" en la carpeta Aplicaciones.

## Paso 2: Preparar la USB

1. **Conecta la memoria USB** a tu Mac
2. **Formatea la USB** (si es necesario):
   - Abre "Utilidad de Discos" (Disk Utility)
   - Selecciona la USB
   - Haz clic en "Borrar"
   - Nombre: "Sonoma" (o cualquier nombre que prefieras)
   - Formato: **Mac OS Extended (Journaled)** o **APFS**
   - Esquema: **GUID Partition Map**
   - Haz clic en "Borrar"

## Paso 3: Crear la USB de Instalación

### Opción A: Usar el Script Automatizado

1. Abre Terminal
2. Navega al directorio del script:
   ```bash
   cd /Users/raul/Downloads/install
   ```
3. Da permisos de ejecución:
   ```bash
   chmod +x crear_usb_sonoma.sh
   ```
4. Ejecuta el script (reemplaza "NombreUSB" con el nombre de tu USB):
   ```bash
   ./crear_usb_sonoma.sh /Volumes/NombreUSB
   ```
5. Ingresa tu contraseña de administrador cuando se solicite
6. Confirma escribiendo "si" cuando se te pregunte

### Opción B: Comando Manual

Si prefieres hacerlo manualmente:

1. Abre Terminal
2. Ejecuta el siguiente comando (reemplaza "NombreUSB" con el nombre de tu USB):
   ```bash
   sudo /Applications/Install\ macOS\ Sonoma.app/Contents/Resources/createinstallmedia --volume /Volumes/NombreUSB
   ```
3. Ingresa tu contraseña de administrador
4. Confirma escribiendo "Y" cuando se te pregunte

**Nota:** El proceso puede tardar entre 15-30 minutos dependiendo de la velocidad de tu USB.

## Paso 4: Verificar la USB

Una vez completado, deberías ver:
- Un mensaje de éxito en Terminal
- La USB renombrada como "Install macOS Sonoma"
- El contenido de la USB con archivos del instalador

## Paso 5: Usar la USB para Instalar macOS

1. **Conecta la USB** a la Mac que quieres reinstalar
2. **Enciende la Mac** manteniendo presionada la tecla **Option (⌥)** inmediatamente después de oír el sonido de arranque
3. **Selecciona la USB** como dispositivo de arranque (debería aparecer como "Install macOS Sonoma")
4. **Sigue las instrucciones** del instalador:
   - Selecciona el idioma
   - Abre "Utilidad de Discos" si necesitas formatear el disco
   - Selecciona "Instalar macOS Sonoma"
   - Sigue el asistente de instalación

## Solución de Problemas

### Error: "No se encontró el instalador"
- Asegúrate de que "Install macOS Sonoma.app" esté en la carpeta Aplicaciones
- Si no está, descárgalo desde la App Store

### Error: "El volumen no existe"
- Verifica que la USB esté conectada y montada
- Verifica el nombre exacto del volumen (puedes verlo en Finder o con `diskutil list`)

### Error de permisos
- Asegúrate de usar `sudo` y tener permisos de administrador
- Verifica que el script tenga permisos de ejecución: `chmod +x crear_usb_sonoma.sh`

### El proceso se detiene o falla
- Asegúrate de que la USB tenga suficiente espacio (mínimo 12 GB)
- Verifica que la USB no esté corrupta (formatea de nuevo)
- Intenta con otra USB si el problema persiste

## Comandos Útiles

Ver todos los discos conectados:
```bash
diskutil list
```

Ver información de un disco específico:
```bash
diskutil info /Volumes/NombreUSB
```

Desmontar un volumen:
```bash
diskutil unmountDisk /dev/diskX
```

## Notas Importantes

- ⚠️ **Este proceso borrará todo el contenido de la USB**
- ⚠️ **Asegúrate de hacer una copia de seguridad** de la Mac que vas a reinstalar
- ⚠️ **El proceso puede tardar 15-30 minutos**, no desconectes la USB durante este tiempo
- ✅ La USB debe tener al menos **12 GB** de espacio libre
- ✅ Usa una USB **USB 3.0 o superior** para mejor velocidad
