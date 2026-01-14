# Construir MacRufus - Aplicación macOS Nativa

## Requisitos

- Xcode 14.0 o superior
- macOS 13.0 o superior
- Swift 5.0 o superior

## Construir la Aplicación

### Opción 1: Desde Xcode (Recomendado)

1. Abre Xcode
2. Selecciona "Open a project or file"
3. Navega a `/Users/raul/Downloads/install/MacRufus.xcodeproj`
4. Selecciona el proyecto y haz clic en "Open"
5. Selecciona el esquema "MacRufus" en la barra superior
6. Presiona `Cmd + B` para construir o `Cmd + R` para ejecutar

### Opción 2: Desde Terminal

```bash
cd /Users/raul/Downloads/install
xcodebuild -project MacRufus.xcodeproj -scheme MacRufus -configuration Release
```

La aplicación se construirá en:
`/Users/raul/Downloads/install/build/Release/MacRufus.app`

## Ejecutar la Aplicación

Después de construir, puedes:

1. **Ejecutar desde Xcode**: Presiona `Cmd + R`
2. **Ejecutar desde Finder**: Navega a la carpeta `build/Release` y haz doble clic en `MacRufus.app`
3. **Mover a Aplicaciones**: Arrastra `MacRufus.app` a `/Applications`

## Características

- ✅ Interfaz nativa de macOS con SwiftUI
- ✅ Lista automática de versiones de macOS
- ✅ Detección automática de USBs
- ✅ Creación de USB de instalación
- ✅ Log en tiempo real
- ✅ Sin dependencias de Python/tkinter

## Notas

- La aplicación requiere permisos de administrador para crear la USB
- Asegúrate de que `gibMacOS` esté en la misma carpeta que el proyecto
- La primera vez que cargues versiones puede tardar unos momentos
