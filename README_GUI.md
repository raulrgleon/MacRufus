# MacRufus - Aplicación Gráfica

MacRufus es una aplicación gráfica tipo Rufus para Mac que te permite crear USBs de instalación de cualquier versión de macOS de forma fácil e intuitiva.

## Características

- ✅ **Interfaz gráfica moderna** - Fácil de usar, sin necesidad de terminal
- ✅ **Lista automática de versiones** - Todas las versiones de macOS disponibles
- ✅ **Descarga automática** - Descarga e instala el instalador si no está disponible
- ✅ **Detección automática de USBs** - Encuentra automáticamente las USBs conectadas
- ✅ **Log en tiempo real** - Ve el progreso de todas las operaciones
- ✅ **Barra de progreso** - Indicador visual del progreso

## Cómo Usar

### Opción 1: Ejecutar directamente

```bash
cd /Users/raul/Downloads/install
python3 MacRufus.py
```

### Opción 2: Usar el script wrapper

```bash
./MacRufus.command
```

O simplemente haz doble clic en `MacRufus.command` en Finder.

## Interfaz

La aplicación tiene una interfaz clara con:

1. **Selector de versión de macOS** - Elige la versión que deseas instalar
2. **Información del instalador** - Muestra detalles de la versión seleccionada
3. **Selector de USB** - Elige la USB donde crear la instalación
4. **Botón de crear** - Inicia el proceso de creación
5. **Log** - Muestra el progreso y mensajes en tiempo real
6. **Barra de progreso** - Indicador visual

## Proceso de Creación

1. **Selecciona la versión de macOS** - La aplicación carga automáticamente todas las versiones disponibles
2. **Verifica el instalador** - Si no está instalado, se descargará automáticamente
3. **Selecciona tu USB** - Elige la USB donde crear la instalación
4. **Confirma y crea** - Haz clic en "Crear USB de Instalación" y confirma
5. **Espera** - El proceso puede tardar 15-30 minutos

## Requisitos

- macOS (cualquier versión reciente)
- Python 3 (incluido en macOS)
- Conexión a Internet (para descargar instaladores)
- USB de al menos 12 GB (recomendado 16 GB o más)
- Permisos de administrador (se solicitará cuando sea necesario)

## Notas Importantes

- ⚠️ **El proceso borrará todo el contenido de la USB**
- ⚠️ **Asegúrate de hacer una copia de seguridad** de la Mac que vas a reinstalar
- ⚠️ **El proceso puede tardar 15-30 minutos**, no cierres la aplicación
- ✅ La USB debe tener al menos **12 GB** de espacio libre
- ✅ Usa una USB **USB 3.0 o superior** para mejor velocidad

## Solución de Problemas

### La aplicación no se abre
- Asegúrate de tener Python 3 instalado: `python3 --version`
- Verifica que tkinter esté disponible: `python3 -c "import tkinter"`

### No se encuentran versiones
- Verifica tu conexión a Internet
- Haz clic en "🔄 Actualizar Lista" para volver a intentar

### No se encuentran USBs
- Asegúrate de que la USB esté conectada y montada
- Haz clic en "🔄 Actualizar" para volver a buscar

### Error al crear USB
- Verifica que la USB tenga suficiente espacio (mínimo 12 GB)
- Asegúrate de que no esté protegida contra escritura
- Intenta formatear la USB primero en Utilidad de Discos

## Uso de la USB Creada

Una vez creada la USB:

1. Conecta la USB a la Mac objetivo
2. Enciende la Mac manteniendo presionada la tecla **Option (⌥)**
3. Selecciona la USB como dispositivo de arranque
4. Sigue las instrucciones del instalador
