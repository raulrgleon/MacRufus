#!/usr/bin/env python3
"""
MacRufus CLI - Versión de línea de comandos mejorada
Una interfaz interactiva mejorada para crear USBs de instalación de macOS
"""

import sys
import os
import time

# Agregar el directorio de gibMacOS al path
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), 'gibMacOS'))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), 'gibMacOS', 'Scripts'))

from gibMacOS import gibMacOS
from Scripts import disk, utils, run

class MacRufusCLI:
    def __init__(self):
        self.u = utils.Utils("MacRufus", interactive=True)
        self.d = disk.Disk()
        self.r = run.Run()
        self.gib = None
        self.base_dir = os.path.dirname(os.path.realpath(__file__))
        
    def clear_screen(self):
        """Limpia la pantalla"""
        os.system('clear')
    
    def print_header(self, title=""):
        """Imprime el encabezado"""
        self.clear_screen()
        print("=" * 80)
        print("  MacRufus - Creador de USB de Instalación de macOS".center(80))
        print("=" * 80)
        if title:
            print(f"\n{title}\n")
    
    def init_gibmacos(self):
        """Inicializa gibMacOS"""
        try:
            self.print_header("Inicializando...")
            print("Conectando con servidores de Apple...")
            self.gib = gibMacOS(interactive=False)
            print("✓ Conexión establecida\n")
            return True
        except Exception as e:
            print(f"✗ Error al inicializar: {e}\n")
            return False
    
    def get_versions(self):
        """Obtiene las versiones disponibles"""
        if not self.gib:
            if not self.init_gibmacos():
                return []
        
        try:
            self.print_header("Obteniendo versiones de macOS...")
            print("Esto puede tardar unos momentos...\n")
            self.gib.set_prods()
            return self.gib.mac_prods
        except Exception as e:
            print(f"✗ Error al obtener versiones: {e}\n")
            return []
    
    def select_version(self, versions):
        """Permite seleccionar una versión"""
        if not versions:
            print("No hay versiones disponibles.")
            return None
        
        self.print_header("Versiones de macOS Disponibles")
        print("\nVersiones disponibles:\n")
        
        for i, v in enumerate(versions, 1):
            version_str = f"{i:2d}. {v['title']} {v['version']}"
            if v['build'].lower() != 'unknown':
                version_str += f" ({v['build']})"
            version_str += f" - {v['size']}"
            print(version_str)
        
        print("\n" + "=" * 80)
        print("M. Menú Principal")
        print("Q. Salir")
        print()
        
        choice = self.u.grab("Selecciona una versión (número): ").strip()
        
        if choice.lower() == 'q':
            self.u.custom_quit()
        if choice.lower() == 'm':
            return None
        
        try:
            index = int(choice) - 1
            if 0 <= index < len(versions):
                return versions[index]
        except ValueError:
            pass
        
        print("Selección inválida.")
        time.sleep(1)
        return self.select_version(versions)
    
    def find_installer(self, product):
        """Busca el instalador"""
        possible_names = [
            f"Install {product['title']}.app",
            f"Install macOS {product['title']}.app",
            f"Install {product['title']} Beta.app"
        ]
        
        for name in possible_names:
            path = os.path.join("/Applications", name)
            if os.path.exists(path):
                return path
        
        # Buscar en Downloads
        download_dir = os.path.join(self.base_dir, "gibMacOS", "macOS Downloads", "publicrelease")
        if os.path.exists(download_dir):
            for folder in os.listdir(download_dir):
                if product['product'] in folder:
                    pkg_path = os.path.join(download_dir, folder, "InstallAssistant.pkg")
                    if os.path.exists(pkg_path):
                        return pkg_path
        
        return None
    
    def install_pkg(self, pkg_path):
        """Instala el paquete"""
        self.print_header("Instalando paquete...")
        print(f"Instalando: {os.path.basename(pkg_path)}\n")
        print("Se te pedirá tu contraseña de administrador.\n")
        
        result = self.r.run({
            "args": ["sudo", "installer", "-pkg", pkg_path, "-target", "/"],
            "stream": True
        })
        
        if result[2] == 0:
            print("\n✓ Instalación completada exitosamente")
            time.sleep(2)
            return True
        else:
            print(f"\n✗ Error durante la instalación: {result[1]}")
            self.u.grab("\nPresiona [Enter] para continuar...")
            return False
    
    def download_and_install(self, product):
        """Descarga e instala el instalador"""
        self.print_header(f"Descargando {product['title']}...")
        print(f"Versión: {product['version']}")
        print(f"Build: {product['build']}")
        print(f"Tamaño: {product['size']}\n")
        print("⚠️  ADVERTENCIA: Esta descarga puede ser muy grande y tardar mucho tiempo.\n")
        
        confirm = self.u.grab("¿Continuar con la descarga? (si/no): ").strip().lower()
        if confirm != 'si':
            return False
        
        try:
            self.gib.download_prod(product)
            
            # Buscar el paquete descargado
            download_dir = os.path.join(self.base_dir, "gibMacOS", "macOS Downloads", "publicrelease")
            pkg_path = None
            
            if os.path.exists(download_dir):
                for folder in os.listdir(download_dir):
                    if product['product'] in folder:
                        pkg_path = os.path.join(download_dir, folder, "InstallAssistant.pkg")
                        if os.path.exists(pkg_path):
                            break
            
            if not pkg_path or not os.path.exists(pkg_path):
                print("No se encontró el paquete descargado.")
                return False
            
            return self.install_pkg(pkg_path)
            
        except Exception as e:
            print(f"Error durante la descarga: {e}")
            return False
    
    def get_usb_volumes(self):
        """Obtiene las USBs disponibles"""
        volumes = self.d.get_mounted_volume_dicts()
        boot_volume = self.d.get_identifier("/")
        usb_volumes = []
        
        for vol in volumes:
            vol_id = vol.get('identifier', '')
            if vol_id and vol_id != boot_volume:
                mount_point = vol.get('mount_point', '')
                if mount_point and mount_point.startswith('/Volumes/') and mount_point != '/':
                    usb_volumes.append(vol)
        
        return usb_volumes
    
    def select_usb(self):
        """Permite seleccionar una USB"""
        volumes = self.get_usb_volumes()
        
        if not volumes:
            self.print_header("No se encontraron USBs")
            print("Por favor, conecta una USB y vuelve a intentar.\n")
            self.u.grab("Presiona [Enter] para continuar...")
            return None
        
        self.print_header("USBs Disponibles")
        print("\nUSBs disponibles:\n")
        
        for i, vol in enumerate(volumes, 1):
            name = vol.get('name', 'Sin nombre')
            mount = vol.get('mount_point', 'Desconocido')
            print(f"{i}. {name} ({mount})")
        
        print("\n" + "=" * 80)
        print("M. Menú Principal")
        print("Q. Salir")
        print()
        
        choice = self.u.grab("Selecciona una USB (número): ").strip()
        
        if choice.lower() == 'q':
            self.u.custom_quit()
        if choice.lower() == 'm':
            return None
        
        try:
            index = int(choice) - 1
            if 0 <= index < len(volumes):
                return volumes[index]
        except ValueError:
            pass
        
        print("Selección inválida.")
        time.sleep(1)
        return self.select_usb()
    
    def create_usb(self, installer_path, usb_volume):
        """Crea la USB de instalación"""
        mount_point = usb_volume.get('mount_point')
        
        if not mount_point or not os.path.exists(mount_point):
            print(f"Error: El volumen {mount_point} no existe o no está montado.")
            return False
        
        createinstallmedia = os.path.join(installer_path, "Contents", "Resources", "createinstallmedia")
        if not os.path.exists(createinstallmedia):
            print(f"Error: No se encontró createinstallmedia en {installer_path}")
            return False
        
        self.print_header("Crear USB de Instalación")
        print(f"Instalador: {installer_path}")
        print(f"USB: {mount_point}\n")
        print("⚠️  ADVERTENCIA: Este proceso borrará TODO el contenido de la USB.\n")
        
        confirm = self.u.grab("¿Estás seguro de continuar? (escribe 'si' para confirmar): ").strip().lower()
        if confirm != 'si':
            print("Operación cancelada.")
            time.sleep(1)
            return False
        
        self.print_header("Creando USB de Instalación...")
        print("Esto puede tardar 15-30 minutos. Por favor, espera...\n")
        
        result = self.r.run({
            "args": ["sudo", createinstallmedia, "--volume", mount_point, "--nointeraction"],
            "stream": True
        })
        
        if result[2] == 0:
            self.print_header("¡Éxito!")
            print("✓ USB de instalación creada exitosamente!\n")
            print("Ahora puedes usar esta USB para instalar macOS:")
            print("  1. Conecta la USB a la Mac objetivo")
            print("  2. Enciende la Mac manteniendo presionada la tecla Option (⌥)")
            print("  3. Selecciona la USB como dispositivo de arranque")
            print("  4. Sigue las instrucciones del instalador\n")
            self.u.grab("Presiona [Enter] para continuar...")
            return True
        else:
            self.print_header("Error")
            print(f"✗ Error al crear la USB de instalación:\n{result[1]}\n")
            self.u.grab("Presiona [Enter] para continuar...")
            return False
    
    def main_menu(self):
        """Menú principal"""
        while True:
            self.print_header("Menú Principal")
            print("1. Crear USB de instalación de macOS")
            print("2. Ver versiones disponibles")
            print("Q. Salir")
            print()
            
            choice = self.u.grab("Selecciona una opción: ").strip().lower()
            
            if choice == 'q':
                self.u.custom_quit()
            elif choice == '1':
                self.create_usb_workflow()
            elif choice == '2':
                versions = self.get_versions()
                if versions:
                    self.select_version(versions)
            else:
                print("Opción inválida.")
                time.sleep(1)
    
    def create_usb_workflow(self):
        """Flujo completo para crear USB"""
        # Obtener versiones
        versions = self.get_versions()
        if not versions:
            self.u.grab("\nPresiona [Enter] para continuar...")
            return
        
        # Seleccionar versión
        selected_version = self.select_version(versions)
        if not selected_version:
            return
        
        # Verificar instalador
        installer_path = self.find_installer(selected_version)
        
        if not installer_path:
            print(f"\nNo se encontró el instalador de {selected_version['title']}.\n")
            print("Opciones:")
            print("1. Descargar e instalar ahora")
            print("2. Cancelar")
            print()
            
            choice = self.u.grab("Selecciona una opción: ").strip()
            
            if choice == '1':
                if not self.download_and_install(selected_version):
                    return
                installer_path = self.find_installer(selected_version)
                if not installer_path:
                    print("No se pudo encontrar el instalador después de la descarga.")
                    self.u.grab("\nPresiona [Enter] para continuar...")
                    return
            else:
                return
        elif installer_path.endswith('.pkg'):
            print(f"\nSe encontró el paquete: {installer_path}\n")
            print("Necesitas instalar este paquete primero.\n")
            
            if not self.install_pkg(installer_path):
                return
            
            installer_path = self.find_installer(selected_version)
            if not installer_path:
                print("No se pudo encontrar el instalador después de la instalación.")
                self.u.grab("\nPresiona [Enter] para continuar...")
                return
        
        # Seleccionar USB
        usb_volume = self.select_usb()
        if not usb_volume:
            return
        
        # Crear USB
        self.create_usb(installer_path, usb_volume)

if __name__ == '__main__':
    try:
        app = MacRufusCLI()
        app.main_menu()
    except KeyboardInterrupt:
        print("\n\nOperación cancelada por el usuario.")
        sys.exit(0)
    except Exception as e:
        print(f"\n\nError inesperado: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
