#!/usr/bin/env python3
"""
MacRufus - Creador de USB de Instalación de macOS
Una aplicación gráfica tipo Rufus para Mac que permite crear USBs de instalación de cualquier versión de macOS
"""

import sys
import os

# Intentar importar tkinter con manejo de errores
try:
    import tkinter as tk
    from tkinter import ttk, messagebox, scrolledtext
    from tkinter import font as tkfont
    TKINTER_AVAILABLE = True
except Exception as e:
    print(f"Error al importar tkinter: {e}")
    print("Intentando usar alternativa...")
    TKINTER_AVAILABLE = False

import subprocess
import shutil
import time
import threading

# Agregar el directorio de gibMacOS al path
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), 'gibMacOS'))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), 'gibMacOS', 'Scripts'))

from gibMacOS import gibMacOS
from Scripts import disk, utils, run

class MacRufusGUI:
    def __init__(self, root):
        self.root = root
        self.root.title("MacRufus - Creador de USB de Instalación de macOS")
        self.root.geometry("900x700")
        self.root.resizable(True, True)
        
        # Variables
        self.base_dir = os.path.dirname(os.path.realpath(__file__))
        self.gib = None
        self.versions = []
        self.selected_version = None
        self.usb_volumes = []
        self.selected_usb = None
        
        # Configurar estilo
        self.setup_style()
        
        # Crear interfaz
        self.create_widgets()
        
        # Inicializar en segundo plano
        self.init_background()
    
    def setup_style(self):
        """Configura el estilo de la aplicación"""
        style = ttk.Style()
        style.theme_use('clam')
        
        # Colores modernos
        self.bg_color = "#f5f5f5"
        self.accent_color = "#007AFF"
        self.text_color = "#1d1d1f"
        
        self.root.configure(bg=self.bg_color)
    
    def create_widgets(self):
        """Crea los widgets de la interfaz"""
        # Frame principal
        main_frame = ttk.Frame(self.root, padding="20")
        main_frame.grid(row=0, column=0, sticky=(tk.W, tk.E, tk.N, tk.S))
        self.root.columnconfigure(0, weight=1)
        self.root.rowconfigure(0, weight=1)
        main_frame.columnconfigure(0, weight=1)
        
        # Título
        title_font = tkfont.Font(family="Helvetica", size=24, weight="bold")
        title_label = tk.Label(
            main_frame, 
            text="MacRufus", 
            font=title_font,
            bg=self.bg_color,
            fg=self.text_color
        )
        title_label.grid(row=0, column=0, pady=(0, 10))
        
        subtitle_label = tk.Label(
            main_frame,
            text="Creador de USB de Instalación de macOS",
            font=tkfont.Font(family="Helvetica", size=12),
            bg=self.bg_color,
            fg="#666666"
        )
        subtitle_label.grid(row=1, column=0, pady=(0, 30))
        
        # Frame para selección de macOS
        macos_frame = ttk.LabelFrame(main_frame, text="1. Seleccionar Versión de macOS", padding="15")
        macos_frame.grid(row=2, column=0, sticky=(tk.W, tk.E), pady=10)
        macos_frame.columnconfigure(0, weight=1)
        
        self.macos_var = tk.StringVar()
        self.macos_combo = ttk.Combobox(macos_frame, textvariable=self.macos_var, state="readonly", width=50)
        self.macos_combo.grid(row=0, column=0, sticky=(tk.W, tk.E), padx=5)
        self.macos_combo.bind("<<ComboboxSelected>>", self.on_macos_selected)
        
        refresh_btn = ttk.Button(macos_frame, text="🔄 Actualizar Lista", command=self.load_versions)
        refresh_btn.grid(row=0, column=1, padx=5)
        
        self.macos_status = tk.Label(macos_frame, text="Cargando versiones...", fg="#666666", bg=self.bg_color)
        self.macos_status.grid(row=1, column=0, columnspan=2, sticky=tk.W, pady=(5, 0))
        
        # Frame para información del instalador
        info_frame = ttk.LabelFrame(main_frame, text="Información del Instalador", padding="15")
        info_frame.grid(row=3, column=0, sticky=(tk.W, tk.E), pady=10)
        info_frame.columnconfigure(1, weight=1)
        
        self.info_text = tk.Text(info_frame, height=4, wrap=tk.WORD, state=tk.DISABLED, bg="#ffffff", relief=tk.FLAT)
        self.info_text.grid(row=0, column=0, columnspan=2, sticky=(tk.W, tk.E), pady=5)
        
        # Frame para selección de USB
        usb_frame = ttk.LabelFrame(main_frame, text="2. Seleccionar USB", padding="15")
        usb_frame.grid(row=4, column=0, sticky=(tk.W, tk.E), pady=10)
        usb_frame.columnconfigure(0, weight=1)
        
        self.usb_var = tk.StringVar()
        self.usb_combo = ttk.Combobox(usb_frame, textvariable=self.usb_var, state="readonly", width=50)
        self.usb_combo.grid(row=0, column=0, sticky=(tk.W, tk.E), padx=5)
        self.usb_combo.bind("<<ComboboxSelected>>", self.on_usb_selected)
        
        refresh_usb_btn = ttk.Button(usb_frame, text="🔄 Actualizar", command=self.load_usb_volumes)
        refresh_usb_btn.grid(row=0, column=1, padx=5)
        
        self.usb_status = tk.Label(usb_frame, text="", fg="#666666", bg=self.bg_color)
        self.usb_status.grid(row=1, column=0, columnspan=2, sticky=tk.W, pady=(5, 0))
        
        # Botón de crear USB
        self.create_btn = ttk.Button(
            main_frame, 
            text="Crear USB de Instalación", 
            command=self.create_usb,
            state=tk.DISABLED
        )
        self.create_btn.grid(row=5, column=0, pady=20, ipady=10)
        
        # Área de log
        log_frame = ttk.LabelFrame(main_frame, text="Log", padding="15")
        log_frame.grid(row=6, column=0, sticky=(tk.W, tk.E, tk.N, tk.S), pady=10)
        log_frame.columnconfigure(0, weight=1)
        log_frame.rowconfigure(0, weight=1)
        main_frame.rowconfigure(6, weight=1)
        
        self.log_text = scrolledtext.ScrolledText(
            log_frame, 
            height=10, 
            wrap=tk.WORD, 
            state=tk.DISABLED,
            bg="#1e1e1e",
            fg="#d4d4d4",
            font=tkfont.Font(family="Menlo", size=10)
        )
        self.log_text.grid(row=0, column=0, sticky=(tk.W, tk.E, tk.N, tk.S))
        
        # Barra de progreso
        self.progress = ttk.Progressbar(main_frame, mode='indeterminate')
        self.progress.grid(row=7, column=0, sticky=(tk.W, tk.E), pady=10)
    
    def log(self, message, level="info"):
        """Agrega un mensaje al log"""
        self.log_text.config(state=tk.NORMAL)
        colors = {
            "info": "#d4d4d4",
            "success": "#4ec9b0",
            "error": "#f48771",
            "warning": "#dcdcaa"
        }
        color = colors.get(level, "#d4d4d4")
        self.log_text.insert(tk.END, f"{message}\n")
        self.log_text.see(tk.END)
        self.log_text.config(state=tk.DISABLED)
        self.root.update()
    
    def init_background(self):
        """Inicializa gibMacOS en segundo plano"""
        self.log("Inicializando MacRufus...", "info")
        # Intentar inicializar, pero no bloquear si falla
        try:
            threading.Thread(target=self.init_gibmacos, daemon=True).start()
        except Exception as e:
            self.log(f"Advertencia: {e}", "warning")
            self.log("Puedes intentar cargar versiones manualmente", "info")
    
    def init_gibmacos(self):
        """Inicializa gibMacOS"""
        try:
            self.log("Conectando con servidores de Apple...", "info")
            # Intentar inicializar gibMacOS
            self.gib = gibMacOS(interactive=False)
            self.log("✓ Conexión establecida", "success")
            self.load_versions()
            self.load_usb_volumes()
        except Exception as e:
            error_msg = str(e)
            self.log(f"⚠ Advertencia al inicializar: {error_msg}", "warning")
            self.log("La aplicación está lista. Puedes intentar cargar versiones manualmente.", "info")
            # No mostrar error modal, solo log
            # Permitir que la aplicación continúe funcionando
    
    def load_versions(self):
        """Carga las versiones de macOS disponibles"""
        if not self.gib:
            self.macos_status.config(text="Esperando inicialización...")
            return
        
        self.log("Obteniendo versiones de macOS disponibles...", "info")
        self.macos_status.config(text="Cargando...")
        self.macos_combo.config(state=tk.DISABLED)
        self.progress.start()
        
        def load():
            try:
                self.gib.set_prods()
                self.versions = self.gib.mac_prods
                
                if not self.versions:
                    self.root.after(0, lambda: self.macos_status.config(text="No se encontraron versiones"))
                    self.root.after(0, lambda: self.log("✗ No se encontraron versiones disponibles", "error"))
                    return
                
                # Crear lista de versiones para el combo
                version_list = []
                for v in self.versions:
                    version_str = f"{v['title']} {v['version']}"
                    if v['build'].lower() != 'unknown':
                        version_str += f" ({v['build']})"
                    version_str += f" - {v['size']}"
                    version_list.append(version_str)
                
                def update_versions():
                    self.macos_combo['values'] = version_list
                    self.macos_combo.config(state="readonly")
                    self.macos_status.config(text=f"{len(version_list)} versiones disponibles")
                    self.log(f"✓ {len(version_list)} versiones encontradas", "success")
                self.root.after(0, update_versions)
                
            except Exception as e:
                self.root.after(0, lambda: self.log(f"✗ Error al cargar versiones: {e}", "error"))
                self.root.after(0, lambda: messagebox.showerror("Error", f"Error al cargar versiones:\n{e}"))
            finally:
                self.root.after(0, lambda: self.progress.stop())
        
        threading.Thread(target=load, daemon=True).start()
    
    def on_macos_selected(self, event=None):
        """Se ejecuta cuando se selecciona una versión de macOS"""
        selection = self.macos_var.get()
        if not selection:
            return
        
        # Encontrar la versión seleccionada
        index = self.macos_combo.current()
        if 0 <= index < len(self.versions):
            self.selected_version = self.versions[index]
            self.update_info()
            self.check_installer()
    
    def update_info(self):
        """Actualiza la información del instalador"""
        if not self.selected_version:
            return
        
        v = self.selected_version
        info = f"Versión: {v['version']}\n"
        info += f"Build: {v['build']}\n"
        info += f"Tamaño: {v['size']}\n"
        info += f"Product ID: {v['product']}"
        
        self.info_text.config(state=tk.NORMAL)
        self.info_text.delete(1.0, tk.END)
        self.info_text.insert(1.0, info)
        self.info_text.config(state=tk.DISABLED)
    
    def check_installer(self):
        """Verifica si el instalador existe"""
        if not self.selected_version:
            return
        
        installer_path = self.find_installer(self.selected_version)
        
        if installer_path:
            if installer_path.endswith('.pkg'):
                self.log(f"✓ Instalador encontrado como paquete: {installer_path}", "success")
            else:
                self.log(f"✓ Instalador encontrado: {installer_path}", "success")
            self.update_create_button()
        else:
            self.log("⚠ Instalador no encontrado. Se descargará automáticamente.", "warning")
            self.update_create_button()
    
    def find_installer(self, product):
        """Busca el instalador en el sistema"""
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
    
    def load_usb_volumes(self):
        """Carga las USBs disponibles"""
        self.log("Buscando USBs conectadas...", "info")
        
        def load():
            try:
                d = disk.Disk()
                volumes = d.get_mounted_volume_dicts()
                boot_volume = d.get_identifier("/")
                
                usb_list = []
                for vol in volumes:
                    vol_id = vol.get('identifier', '')
                    if vol_id and vol_id != boot_volume:
                        mount_point = vol.get('mount_point', '')
                        if mount_point and mount_point.startswith('/Volumes/') and mount_point != '/':
                            name = vol.get('name', 'Sin nombre')
                            usb_list.append((name, mount_point, vol))
                
                self.usb_volumes = usb_list
                volume_names = [f"{name} ({mount})" for name, mount, _ in usb_list]
                
                def update_usbs():
                    self.usb_combo['values'] = volume_names
                    self.usb_combo.config(state="readonly" if volume_names else tk.DISABLED)
                    self.usb_status.config(text=f"{len(usb_list)} USB(s) encontrada(s)" if usb_list else "No se encontraron USBs")
                    self.log(f"✓ {len(usb_list)} USB(s) encontrada(s)", "success" if usb_list else "warning")
                    self.update_create_button()
                self.root.after(0, update_usbs)
                
            except Exception as e:
                self.root.after(0, lambda: self.log(f"✗ Error al cargar USBs: {e}", "error"))
        
        threading.Thread(target=load, daemon=True).start()
    
    def on_usb_selected(self, event=None):
        """Se ejecuta cuando se selecciona una USB"""
        selection = self.usb_var.get()
        if not selection:
            return
        
        index = self.usb_combo.current()
        if 0 <= index < len(self.usb_volumes):
            self.selected_usb = self.usb_volumes[index][2]
            self.log(f"USB seleccionada: {self.usb_volumes[index][0]}", "info")
            self.update_create_button()
    
    def update_create_button(self):
        """Actualiza el estado del botón de crear"""
        can_create = self.selected_version is not None and self.selected_usb is not None
        self.create_btn.config(state=tk.NORMAL if can_create else tk.DISABLED)
    
    def create_usb(self):
        """Crea la USB de instalación"""
        if not self.selected_version or not self.selected_usb:
            messagebox.showwarning("Advertencia", "Por favor, selecciona una versión de macOS y una USB")
            return
        
        # Confirmar
        mount_point = self.selected_usb.get('mount_point', '')
        version_name = self.selected_version['title']
        
        response = messagebox.askyesno(
            "Confirmar",
            f"¿Estás seguro de crear la USB de instalación?\n\n"
            f"Versión: {version_name}\n"
            f"USB: {mount_point}\n\n"
            f"⚠️ ADVERTENCIA: Este proceso borrará TODO el contenido de la USB.",
            icon='warning'
        )
        
        if not response:
            return
        
        # Deshabilitar controles
        self.create_btn.config(state=tk.DISABLED)
        self.macos_combo.config(state=tk.DISABLED)
        self.usb_combo.config(state=tk.DISABLED)
        self.progress.start()
        
        # Ejecutar en segundo plano
        threading.Thread(target=self.create_usb_thread, daemon=True).start()
    
    def create_usb_thread(self):
        """Hilo para crear la USB"""
        try:
            self.log("Iniciando proceso de creación de USB...", "info")
            
            # Paso 1: Verificar/instalar instalador
            installer_path = self.find_installer(self.selected_version)
            
            if not installer_path:
                self.log("Instalador no encontrado. Descargando...", "info")
                if not self.download_and_install():
                    return
                installer_path = self.find_installer(self.selected_version)
            
            if installer_path.endswith('.pkg'):
                self.log("Instalando paquete...", "info")
                if not self.install_pkg(installer_path):
                    return
                installer_path = self.find_installer(self.selected_version)
            
            if not installer_path or not os.path.exists(installer_path):
                self.root.after(0, lambda: messagebox.showerror("Error", "No se pudo encontrar el instalador"))
                return
            
            # Paso 2: Crear USB
            self.log(f"Creando USB de instalación en {self.selected_usb.get('mount_point')}...", "info")
            self.log("Esto puede tardar 15-30 minutos. Por favor, espera...", "warning")
            
            mount_point = self.selected_usb.get('mount_point')
            createinstallmedia = os.path.join(installer_path, "Contents", "Resources", "createinstallmedia")
            
            if not os.path.exists(createinstallmedia):
                self.root.after(0, lambda: messagebox.showerror("Error", "No se encontró createinstallmedia"))
                return
            
            # Ejecutar createinstallmedia
            r = run.Run()
            result = r.run({
                "args": ["sudo", createinstallmedia, "--volume", mount_point, "--nointeraction"],
                "stream": True
            })
            
            if result[2] == 0:
                self.log("✓ USB de instalación creada exitosamente!", "success")
                self.root.after(0, lambda: messagebox.showinfo(
                    "¡Éxito!",
                    "USB de instalación creada exitosamente!\n\n"
                    "Ahora puedes usar esta USB para instalar macOS:\n"
                    "1. Conecta la USB a la Mac objetivo\n"
                    "2. Enciende la Mac manteniendo presionada la tecla Option (⌥)\n"
                    "3. Selecciona la USB como dispositivo de arranque\n"
                    "4. Sigue las instrucciones del instalador"
                ))
            else:
                self.log(f"✗ Error al crear USB: {result[1]}", "error")
                self.root.after(0, lambda: messagebox.showerror("Error", f"Error al crear la USB:\n{result[1]}"))
        
        except Exception as e:
            self.log(f"✗ Error inesperado: {e}", "error")
            self.root.after(0, lambda: messagebox.showerror("Error", f"Error inesperado:\n{e}"))
        finally:
            self.root.after(0, lambda: self.progress.stop())
            self.root.after(0, lambda: self.create_btn.config(state=tk.NORMAL))
            self.root.after(0, lambda: self.macos_combo.config(state="readonly"))
            self.root.after(0, lambda: self.usb_combo.config(state="readonly"))
    
    def download_and_install(self):
        """Descarga e instala el instalador"""
        try:
            self.log(f"Descargando {self.selected_version['title']}...", "info")
            self.log(f"Tamaño: {self.selected_version['size']}", "info")
            
            # Descargar usando gibMacOS
            self.gib.download_prod(self.selected_version)
            
            # Buscar el paquete descargado
            download_dir = os.path.join(self.base_dir, "gibMacOS", "macOS Downloads", "publicrelease")
            pkg_path = None
            
            if os.path.exists(download_dir):
                for folder in os.listdir(download_dir):
                    if self.selected_version['product'] in folder:
                        pkg_path = os.path.join(download_dir, folder, "InstallAssistant.pkg")
                        if os.path.exists(pkg_path):
                            break
            
            if not pkg_path or not os.path.exists(pkg_path):
                self.log("✗ No se encontró el paquete descargado", "error")
                return False
            
            # Instalar el paquete
            return self.install_pkg(pkg_path)
            
        except Exception as e:
            self.log(f"✗ Error durante la descarga: {e}", "error")
            return False
    
    def install_pkg(self, pkg_path):
        """Instala el paquete InstallAssistant.pkg"""
        try:
            self.log(f"Instalando paquete: {os.path.basename(pkg_path)}...", "info")
            self.log("Se te pedirá tu contraseña de administrador.", "warning")
            
            r = run.Run()
            result = r.run({
                "args": ["sudo", "installer", "-pkg", pkg_path, "-target", "/"],
                "stream": True
            })
            
            if result[2] == 0:
                self.log("✓ Instalación completada exitosamente", "success")
                return True
            else:
                self.log(f"✗ Error durante la instalación: {result[1]}", "error")
                return False
        except Exception as e:
            self.log(f"✗ Error al instalar: {e}", "error")
            return False

def main():
    if not TKINTER_AVAILABLE:
        print("ERROR: No se pudo importar tkinter.")
        print("Por favor, verifica que Python tenga tkinter instalado.")
        print("\nAlternativa: Usa los scripts de línea de comandos:")
        print("  ./crear_usb_sonoma.sh /Volumes/NombreUSB")
        sys.exit(1)
    
    try:
        root = tk.Tk()
        app = MacRufusGUI(root)
        root.mainloop()
    except Exception as e:
        print(f"Error al iniciar la aplicación: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

if __name__ == '__main__':
    main()
