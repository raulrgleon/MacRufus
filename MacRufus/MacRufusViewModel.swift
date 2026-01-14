//
//  MacRufusViewModel.swift
//  MacRufus
//
//  Created for MacRufus
//

import SwiftUI
import Foundation
import Combine
import Security
import ServiceManagement

enum LogLevel {
    case info, success, warning, error
}

struct MacOSVersion: Identifiable {
    let id: String
    let title: String
    let version: String
    let build: String
    let size: String
    let productID: String
    
    var displayName: String {
        var name = "\(title) \(version)"
        if build.lowercased() != "unknown" {
            name += " (\(build))"
        }
        name += " - \(size)"
        return name
    }
}

struct USBVolume: Identifiable {
    let id: String
    let name: String
    let mountPoint: String
    let identifier: String
}

@MainActor
class MacRufusViewModel: ObservableObject {
    @Published var versions: [MacOSVersion] = []
    @Published var selectedVersionIndex: Int = -1
    @Published var usbVolumes: [USBVolume] = []
    @Published var selectedUSBIndex: Int = -1
    @Published var isLoadingVersions = false
    @Published var isCreatingUSB = false
    @Published var logMessages: [String] = []
    @Published var logLevels: [LogLevel] = []
    
    var selectedVersion: MacOSVersion? {
        guard selectedVersionIndex >= 0 && selectedVersionIndex < versions.count else {
            return nil
        }
        return versions[selectedVersionIndex]
    }
    
    var selectedUSB: USBVolume? {
        guard selectedUSBIndex >= 0 && selectedUSBIndex < usbVolumes.count else {
            return nil
        }
        return usbVolumes[selectedUSBIndex]
    }
    
    var canCreateUSB: Bool {
        selectedVersion != nil && selectedUSB != nil && !isCreatingUSB
    }
    
    private let baseDir: String
    private var gibMacOSProcess: Process?
    private let logFilePath: String
    
    init() {
        // Buscar el directorio del proyecto que contiene gibMacOS
        // Intentar varios lugares posibles
        var foundBaseDir: String? = nil
        
        // 1. Buscar en el directorio padre del bundle (para desarrollo)
        let bundlePath = Bundle.main.bundlePath
        let bundleParent = (bundlePath as NSString).deletingLastPathComponent
        let possibleDirs = [
            bundleParent,
            NSHomeDirectory() + "/Downloads/install",
            "/Users/raul/Downloads/install",
            FileManager.default.currentDirectoryPath
        ]
        
        for dir in possibleDirs {
            let gibmacosPath = (dir as NSString).appendingPathComponent("gibMacOS/gibMacOS.py")
            if FileManager.default.fileExists(atPath: gibmacosPath) {
                foundBaseDir = dir
                break
            }
        }
        
        // Si no se encuentra, usar el directorio padre del bundle como fallback
        baseDir = foundBaseDir ?? bundleParent
        
        // Configurar archivo de log
        let logDir = NSHomeDirectory() + "/Desktop"
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = dateFormatter.string(from: Date())
        logFilePath = "\(logDir)/MacRufus_\(timestamp).log"
        
        // Crear archivo de log inicial
        initializeLogFile()
        
        log("MacRufus inicializado", level: .info)
        log("Directorio base: \(baseDir)", level: .info)
        log("Archivo de log: \(logFilePath)", level: .info)
    }
    
    private func initializeLogFile() {
        let header = """
        ========================================
        MacRufus - Log de Sesión
        Fecha: \(Date())
        ========================================
        
        """
        
        if let data = header.data(using: .utf8) {
            FileManager.default.createFile(atPath: logFilePath, contents: data, attributes: nil)
        }
    }
    
    private func writeToLogFile(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let logEntry = "[\(timestamp)] \(message)\n"
        
        if let data = logEntry.data(using: .utf8) {
            if let fileHandle = FileHandle(forWritingAtPath: logFilePath) {
                fileHandle.seekToEndOfFile()
                fileHandle.write(data)
                fileHandle.closeFile()
            } else {
                // Si no existe, crear el archivo
                try? logEntry.write(toFile: logFilePath, atomically: true, encoding: .utf8)
            }
        }
    }
    
    func log(_ message: String, level: LogLevel = .info) {
        let prefix: String
        switch level {
        case .info: prefix = "ℹ️"
        case .success: prefix = "✓"
        case .warning: prefix = "⚠️"
        case .error: prefix = "✗"
        }
        
        let logMessage = "\(prefix) \(message)"
        logMessages.append(logMessage)
        logLevels.append(level)
        
        // Escribir al archivo de log
        let fileLogMessage = "[\(levelString(level))] \(message)"
        writeToLogFile(fileLogMessage)
        
        // Mantener solo los últimos 1000 mensajes
        if logMessages.count > 1000 {
            logMessages.removeFirst()
            logLevels.removeFirst()
        }
    }
    
    private func levelString(_ level: LogLevel) -> String {
        switch level {
        case .info: return "INFO"
        case .success: return "SUCCESS"
        case .warning: return "WARNING"
        case .error: return "ERROR"
        }
    }
    
    func loadVersions() {
        guard !isLoadingVersions else { return }
        
        isLoadingVersions = true
        log("Cargando versiones de macOS...", level: .info)
        
        Task {
            do {
                let versions = try await fetchMacOSVersions()
                await MainActor.run {
                    self.versions = versions
                    self.isLoadingVersions = false
                    if versions.isEmpty {
                        self.log("No se encontraron versiones disponibles", level: .warning)
                    } else {
                        self.log("\(versions.count) versiones encontradas", level: .success)
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoadingVersions = false
                    self.log("Error al cargar versiones: \(error.localizedDescription)", level: .error)
                }
            }
        }
    }
    
    func loadUSBVolumes() {
        log("Buscando USBs...", level: .info)
        
        Task {
            let volumes = await getUSBVolumes()
            await MainActor.run {
                self.usbVolumes = volumes
                if volumes.isEmpty {
                    self.log("No se encontraron USBs. Conecta una USB y vuelve a intentar.", level: .warning)
                } else {
                    self.log("\(volumes.count) USB(s) encontrada(s)", level: .success)
                }
            }
        }
    }
    
    func createUSB() {
        guard let version = selectedVersion, let usb = selectedUSB else {
            log("Por favor, selecciona una versión de macOS y una USB", level: .warning)
            return
        }
        
        // Mostrar diálogo de confirmación
        let alert = NSAlert()
        alert.messageText = "Confirmar creación de USB"
        alert.informativeText = """
        ¿Estás seguro de crear la USB de instalación?
        
        Versión: \(version.title) \(version.version)
        USB: \(usb.name) (\(usb.mountPoint))
        
        ⚠️ ADVERTENCIA: Este proceso borrará TODO el contenido de la USB.
        """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Continuar")
        alert.addButton(withTitle: "Cancelar")
        
        if alert.runModal() == .alertFirstButtonReturn {
            isCreatingUSB = true
            log("Iniciando creación de USB de instalación...", level: .info)
            
            Task {
                await performCreateUSB(version: version, usb: usb)
            }
        }
    }
    
    private func performCreateUSB(version: MacOSVersion, usb: USBVolume) async {
        // 1. Verificar/instalar instalador
        log("Verificando instalador...", level: .info)
        var installerPath = await findInstaller(for: version)
        
        if installerPath == nil {
            log("Instalador no encontrado. Necesitas descargarlo primero.", level: .warning)
            await MainActor.run {
                self.isCreatingUSB = false
            }
            return
        }
        
        if installerPath!.hasSuffix(".pkg") {
            log("Instalando paquete...", level: .info)
            let success = await installPackage(at: installerPath!)
            if !success {
                await MainActor.run {
                    self.isCreatingUSB = false
                }
                return
            }
            installerPath = await findInstaller(for: version)
        }
        
        guard let finalInstallerPath = installerPath,
              FileManager.default.fileExists(atPath: finalInstallerPath) else {
            log("No se pudo encontrar el instalador", level: .error)
            await MainActor.run {
                self.isCreatingUSB = false
            }
            return
        }
        
        // 2. Crear USB
        log("Creando USB de instalación...", level: .info)
        log("Esto puede tardar 15-30 minutos. Por favor, espera...", level: .warning)
        
        let success = await runCreateInstallMedia(installerPath: finalInstallerPath, usbMountPoint: usb.mountPoint)
        
        await MainActor.run {
            if success {
                self.log("✓ USB de instalación creada exitosamente!", level: .success)
                self.log("Ahora puedes usar esta USB para instalar macOS:", level: .info)
                self.log("1. Conecta la USB a la Mac objetivo", level: .info)
                self.log("2. Enciende la Mac manteniendo presionada la tecla Option (⌥)", level: .info)
                self.log("3. Selecciona la USB como dispositivo de arranque", level: .info)
            } else {
                self.log("✗ Error al crear la USB de instalación", level: .error)
            }
            self.isCreatingUSB = false
        }
    }
    
    // MARK: - Helper Methods
    
    private func fetchMacOSVersions() async throws -> [MacOSVersion] {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                // Buscar el script en el bundle de recursos primero, luego en el directorio base
                var scriptPath: String?
                
                if let bundlePath = Bundle.main.resourcePath {
                    let bundleScriptPath = "\(bundlePath)/get_macos_versions.py"
                    if FileManager.default.fileExists(atPath: bundleScriptPath) {
                        scriptPath = bundleScriptPath
                    }
                }
                
                // Si no está en el bundle, buscar en el directorio base
                if scriptPath == nil {
                    let baseScriptPath = "\(self.baseDir)/MacRufus/get_macos_versions.py"
                    if FileManager.default.fileExists(atPath: baseScriptPath) {
                        scriptPath = baseScriptPath
                    }
                }
                
                guard let finalScriptPath = scriptPath else {
                    continuation.resume(throwing: NSError(domain: "MacRufus", code: 1, userInfo: [NSLocalizedDescriptionKey: "No se encontró get_macos_versions.py"]))
                    return
                }
                
                // Pasar el directorio base como argumento al script
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
                process.arguments = [finalScriptPath, self.baseDir]
                
                let pipe = Pipe()
                let errorPipe = Pipe()
                process.standardOutput = pipe
                process.standardError = errorPipe
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    if let jsonString = String(data: data, encoding: .utf8),
                       let jsonData = jsonString.data(using: .utf8),
                       let jsonArray = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] {
                        
                        var versions: [MacOSVersion] = []
                        for item in jsonArray {
                            if let id = item["id"] as? String,
                               let title = item["title"] as? String,
                               let version = item["version"] as? String,
                               let build = item["build"] as? String,
                               let size = item["size"] as? String,
                               let productID = item["productID"] as? String {
                                versions.append(MacOSVersion(
                                    id: id,
                                    title: title,
                                    version: version,
                                    build: build,
                                    size: size,
                                    productID: productID
                                ))
                            }
                        }
                        continuation.resume(returning: versions)
                    } else {
                        // Leer error si hay
                        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                        if let errorString = String(data: errorData, encoding: .utf8) {
                            continuation.resume(throwing: NSError(domain: "MacRufus", code: 1, userInfo: [NSLocalizedDescriptionKey: errorString]))
                        } else {
                            continuation.resume(returning: [])
                        }
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    private func getUSBVolumes() async -> [USBVolume] {
        // Obtener el boot volume primero
        let bootVolume = await getBootVolumeIdentifier()
        
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
                process.arguments = ["list", "-plist"]
                
                let pipe = Pipe()
                process.standardOutput = pipe
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    if let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                       let allDisks = plist["AllDisksAndPartitions"] as? [[String: Any]] {
                        
                        var volumes: [USBVolume] = []
                        
                        for disk in allDisks {
                            if let partitions = disk["Partitions"] as? [[String: Any]] {
                                for partition in partitions {
                                    if let identifier = partition["DeviceIdentifier"] as? String,
                                       identifier != bootVolume,
                                       let mountPoint = partition["MountPoint"] as? String,
                                       mountPoint.hasPrefix("/Volumes/"),
                                       mountPoint != "/",
                                       let volumeName = partition["VolumeName"] as? String {
                                        volumes.append(USBVolume(
                                            id: identifier,
                                            name: volumeName,
                                            mountPoint: mountPoint,
                                            identifier: identifier
                                        ))
                                    }
                                }
                            }
                        }
                        
                        continuation.resume(returning: volumes)
                    } else {
                        continuation.resume(returning: [])
                    }
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }
    }
    
    nonisolated private func getBootVolumeIdentifier() async -> String {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
                process.arguments = ["info", "-plist", "/"]
                
                let pipe = Pipe()
                process.standardOutput = pipe
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    if let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                       let identifier = plist["DeviceIdentifier"] as? String {
                        continuation.resume(returning: identifier)
                        return
                    }
                } catch {
                    // Ignorar error
                }
                
                continuation.resume(returning: "")
            }
        }
    }
    
    private func findInstaller(for version: MacOSVersion) async -> String? {
        // Buscar en /Applications
        let possibleNames = [
            "Install \(version.title).app",
            "Install macOS \(version.title).app",
            "Install \(version.title) Beta.app"
        ]
        
        for name in possibleNames {
            let path = "/Applications/\(name)"
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        // Buscar en Downloads
        let downloadDir = "\(baseDir)/gibMacOS/macOS Downloads/publicrelease"
        if let contents = try? FileManager.default.contentsOfDirectory(atPath: downloadDir) {
            for folder in contents {
                if folder.contains(version.productID) {
                    let pkgPath = "\(downloadDir)/\(folder)/InstallAssistant.pkg"
                    if FileManager.default.fileExists(atPath: pkgPath) {
                        return pkgPath
                    }
                }
            }
        }
        
        return nil
    }
    
    private func installPackage(at path: String) async -> Bool {
        return await executePrivilegedCommand(
            command: "/usr/sbin/installer",
            arguments: ["-pkg", path, "-target", "/"],
            description: "Instalar paquete de macOS"
        )
    }
    
    private func runCreateInstallMedia(installerPath: String, usbMountPoint: String) async -> Bool {
        let createInstallMediaPath = "\(installerPath)/Contents/Resources/createinstallmedia"
        
        guard FileManager.default.fileExists(atPath: createInstallMediaPath) else {
            await MainActor.run {
                self.log("No se encontró createinstallmedia", level: .error)
            }
            return false
        }
        
        // Asegurar que el volumen esté montado y tenga permisos correctos
        await MainActor.run {
            self.log("Verificando permisos del volumen...", level: .info)
        }
        
        // Verificar y montar el volumen si es necesario
        let mountSuccess = await ensureVolumeMounted(mountPoint: usbMountPoint)
        if !mountSuccess {
            await MainActor.run {
                self.log("No se pudo montar el volumen", level: .error)
            }
            return false
        }
        
        // No intentar cambiar permisos - createinstallmedia maneja esto internamente
        
        // Ejecutar createinstallmedia directamente (no a través de script)
        return await executeCreateInstallMediaDirect(
            createInstallMediaPath: createInstallMediaPath,
            usbMountPoint: usbMountPoint
        )
    }
    
    private func ensureVolumeMounted(mountPoint: String) async -> Bool {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                // Verificar si el volumen está montado
                if FileManager.default.fileExists(atPath: mountPoint) {
                    continuation.resume(returning: true)
                    return
                }
                
                // Intentar montar el volumen
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
                process.arguments = ["mount", mountPoint]
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    continuation.resume(returning: process.terminationStatus == 0)
                } catch {
                    continuation.resume(returning: false)
                }
            }
        }
    }
    
    private func executeCreateInstallMediaDirect(createInstallMediaPath: String, usbMountPoint: String) async -> Bool {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                // El problema es que osascript no hereda permisos correctamente
                // Usar un enfoque diferente: ejecutar el comando directamente sin redirecciones
                // que puedan interferir con los permisos
                let tempScript = NSTemporaryDirectory() + "macrufus_create_\(UUID().uuidString).sh"
                
                // Escapar las rutas correctamente
                let escapedPath = createInstallMediaPath.replacingOccurrences(of: "\"", with: "\\\"")
                let escapedVolume = usbMountPoint.replacingOccurrences(of: "\"", with: "\\\"")
                
                // Crear script simple que ejecute el comando directamente
                var scriptContent = "#!/bin/bash\n"
                scriptContent += "export PATH=\"/usr/bin:/bin:/usr/sbin:/sbin:$PATH\"\n"
                scriptContent += "exec \"\(escapedPath)\" --volume \"\(escapedVolume)\" --nointeraction\n"
                
                do {
                    try scriptContent.write(toFile: tempScript, atomically: true, encoding: .utf8)
                    
                    // Hacer el script ejecutable
                    let chmodProcess = Process()
                    chmodProcess.executableURL = URL(fileURLWithPath: "/bin/chmod")
                    chmodProcess.arguments = ["+x", tempScript]
                    try chmodProcess.run()
                    chmodProcess.waitUntilExit()
                    
                    // Ejecutar con osascript - pero sin capturar output que pueda causar problemas
                    let escapedScript = tempScript.replacingOccurrences(of: "\"", with: "\\\"")
                    let appleScript = """
                    do shell script "\(escapedScript)" with administrator privileges
                    """
                    
                    Task { @MainActor in
                        self.log("Ejecutando createinstallmedia con privilegios de administrador...", level: .info)
                        self.log("Por favor, ingresa tu contraseña cuando se solicite", level: .info)
                    }
                    
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                    process.arguments = ["-e", appleScript]
                    
                    let pipe = Pipe()
                    let errorPipe = Pipe()
                    process.standardOutput = pipe
                    process.standardError = errorPipe
                    
                    // Capturar output básico (sin procesamiento complejo)
                    var outputLines: [String] = []
                    pipe.fileHandleForReading.readabilityHandler = { handle in
                        let data = handle.availableData
                        if !data.isEmpty, let output = String(data: data, encoding: .utf8) {
                            let lines = output.components(separatedBy: .newlines)
                            for line in lines where !line.isEmpty {
                                outputLines.append(line)
                                Task { @MainActor in
                                    self.log(line.trimmingCharacters(in: .whitespacesAndNewlines), level: .info)
                                }
                            }
                        }
                    }
                    
                    errorPipe.fileHandleForReading.readabilityHandler = { handle in
                        let data = handle.availableData
                        if !data.isEmpty, let error = String(data: data, encoding: .utf8) {
                            let lines = error.components(separatedBy: .newlines)
                            for line in lines where !line.isEmpty {
                                Task { @MainActor in
                                    self.log(line.trimmingCharacters(in: .whitespacesAndNewlines), level: .error)
                                }
                            }
                        }
                    }
                    
                    try process.run()
                    process.waitUntilExit()
                    
                    pipe.fileHandleForReading.readabilityHandler = nil
                    errorPipe.fileHandleForReading.readabilityHandler = nil
                    
                    // Leer cualquier output restante
                    let remainingOutput = pipe.fileHandleForReading.readDataToEndOfFile()
                    let remainingError = errorPipe.fileHandleForReading.readDataToEndOfFile()
                    
                    if let output = String(data: remainingOutput, encoding: .utf8), !output.isEmpty {
                        Task { @MainActor in
                            self.log(output.trimmingCharacters(in: .whitespacesAndNewlines), level: .info)
                        }
                    }
                    
                    if let error = String(data: remainingError, encoding: .utf8), !error.isEmpty {
                        Task { @MainActor in
                            self.log("Error: \(error.trimmingCharacters(in: .whitespacesAndNewlines))", level: .error)
                        }
                    }
                    
                    // Limpiar script temporal
                    try? FileManager.default.removeItem(atPath: tempScript)
                    
                    if process.terminationStatus == 0 {
                        continuation.resume(returning: true)
                    } else {
                        continuation.resume(returning: false)
                    }
                } catch {
                    try? FileManager.default.removeItem(atPath: tempScript)
                    Task { @MainActor in
                        self.log("Error al ejecutar comando: \(error.localizedDescription)", level: .error)
                    }
                    continuation.resume(returning: false)
                }
            }
        }
    }
    
    // Helper para ejecutar comandos con privilegios usando osascript
    private func executePrivilegedCommand(command: String, arguments: [String], description: String, captureOutput: Bool = false) async -> Bool {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                // Crear un script temporal que ejecute el comando
                let tempScript = NSTemporaryDirectory() + "macrufus_\(UUID().uuidString).sh"
                
                // Construir el script bash
                var scriptContent = "#!/bin/bash\n"
                scriptContent += "set -e\n"
                scriptContent += "\"\(command)\""
                for arg in arguments {
                    scriptContent += " \"\(arg.replacingOccurrences(of: "\"", with: "\\\""))\""
                }
                if captureOutput {
                    scriptContent += " 2>&1 | while IFS= read -r line; do echo \"$line\"; done"
                }
                
                do {
                    try scriptContent.write(toFile: tempScript, atomically: true, encoding: .utf8)
                    
                    // Hacer el script ejecutable
                    let chmodProcess = Process()
                    chmodProcess.executableURL = URL(fileURLWithPath: "/bin/chmod")
                    chmodProcess.arguments = ["+x", tempScript]
                    try chmodProcess.run()
                    chmodProcess.waitUntilExit()
                    
                    // Ejecutar con osascript para solicitar privilegios
                    let appleScript = """
                    do shell script "\(tempScript.replacingOccurrences(of: "\"", with: "\\\""))" with administrator privileges
                    """
                    
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                    process.arguments = ["-e", appleScript]
                    
                    let pipe = Pipe()
                    let errorPipe = Pipe()
                    process.standardOutput = pipe
                    process.standardError = errorPipe
                    
                    // Capturar output si es necesario
                    if captureOutput {
                        pipe.fileHandleForReading.readabilityHandler = { handle in
                            let data = handle.availableData
                            if let output = String(data: data, encoding: .utf8), !output.isEmpty {
                                Task { @MainActor in
                                    self.log(output.trimmingCharacters(in: .whitespacesAndNewlines), level: .info)
                                }
                            }
                        }
                    }
                    
                    try process.run()
                    process.waitUntilExit()
                    
                    if captureOutput {
                        pipe.fileHandleForReading.readabilityHandler = nil
                    }
                    
                    // Limpiar script temporal
                    try? FileManager.default.removeItem(atPath: tempScript)
                    
                    if process.terminationStatus == 0 {
                        continuation.resume(returning: true)
                    } else {
                        // Leer error si hay
                        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                        if let errorString = String(data: errorData, encoding: .utf8), !errorString.isEmpty {
                            Task { @MainActor in
                                self.log("Error: \(errorString)", level: .error)
                            }
                        }
                        continuation.resume(returning: false)
                    }
                } catch {
                    // Limpiar script temporal en caso de error
                    try? FileManager.default.removeItem(atPath: tempScript)
                    Task { @MainActor in
                        self.log("Error al ejecutar comando: \(error.localizedDescription)", level: .error)
                    }
                    continuation.resume(returning: false)
                }
            }
        }
    }
}
