#!/usr/bin/env python3
"""
Script helper para obtener versiones de macOS desde gibMacOS
"""

import sys
import os
import json

# Determinar el directorio base
# Si se pasa como argumento, usarlo
# Si no, buscar en varios lugares posibles
script_path = os.path.realpath(__file__)
script_dir = os.path.dirname(script_path)

base_dir = None

# 1. Si se pasa como argumento, usarlo
if len(sys.argv) > 1:
    base_dir = sys.argv[1]
    if not os.path.isabs(base_dir):
        base_dir = os.path.abspath(base_dir)

# 2. Si estamos en un bundle, buscar en varios lugares
if base_dir is None and '.app/Contents/Resources' in script_path:
    # Estamos en un bundle: .app/Contents/Resources/get_macos_versions.py
    # Intentar varios lugares:
    # - Directorio padre del bundle (donde está la app compilada)
    # - Directorio del proyecto original (si está en Downloads/install)
    possible_dirs = [
        os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(script_path)))),  # .app/../
        os.path.expanduser("~/Downloads/install"),  # Directorio del proyecto original
        "/Users/raul/Downloads/install",  # Ruta absoluta del proyecto
    ]
    
    for possible_dir in possible_dirs:
        gibmacos_path = os.path.join(possible_dir, 'gibMacOS', 'gibMacOS.py')
        if os.path.exists(gibmacos_path):
            base_dir = possible_dir
            break

# 3. Si estamos en el proyecto, usar el directorio padre
if base_dir is None:
    base_dir = os.path.dirname(script_dir)

# Verificar que gibMacOS existe
gibmacos_path = os.path.join(base_dir, 'gibMacOS', 'gibMacOS.py')
if not os.path.exists(gibmacos_path):
    print(json.dumps({"error": f"No se encontró gibMacOS en {base_dir}"}), file=sys.stderr)
    sys.exit(1)

# Agregar paths
sys.path.insert(0, os.path.join(base_dir, 'gibMacOS'))
sys.path.insert(0, os.path.join(base_dir, 'gibMacOS', 'Scripts'))

try:
    from gibMacOS import gibMacOS
    
    g = gibMacOS(interactive=False)
    g.set_prods()
    
    versions = []
    for prod in g.mac_prods:
        versions.append({
            "id": prod["product"],
            "title": prod["title"],
            "version": prod["version"],
            "build": prod["build"],
            "size": prod["size"],
            "productID": prod["product"]
        })
    
    print(json.dumps(versions, indent=2))
except Exception as e:
    print(json.dumps({"error": str(e)}), file=sys.stderr)
    sys.exit(1)
