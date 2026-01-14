//
//  ContentView.swift
//  MacRufus
//
//  Created for MacRufus
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = MacRufusViewModel()
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HeaderView()
            
            Divider()
            
            // Main Content
            ScrollView {
                VStack(spacing: 20) {
                    // macOS Version Selection
                    VersionSelectionView(viewModel: viewModel)
                    
                    Divider()
                    
                    // USB Selection
                    USBSelectionView(viewModel: viewModel)
                    
                    Divider()
                    
                    // Action Button
                    ActionButtonView(viewModel: viewModel)
                    
                    Divider()
                    
                    // Log View
                    LogView(viewModel: viewModel)
                }
                .padding()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            viewModel.loadVersions()
            viewModel.loadUSBVolumes()
        }
    }
}

struct HeaderView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("MacRufus")
                .font(.system(size: 32, weight: .bold))
            Text("Creador de USB de Instalación de macOS")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(NSColor.controlBackgroundColor))
    }
}

struct VersionSelectionView: View {
    @ObservedObject var viewModel: MacRufusViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("1. Seleccionar Versión de macOS")
                .font(.headline)
            
            HStack {
                Picker("Versión de macOS", selection: $viewModel.selectedVersionIndex) {
                    if viewModel.isLoadingVersions {
                        Text("Cargando...").tag(-1)
                    } else if viewModel.versions.isEmpty {
                        Text("No hay versiones disponibles").tag(-1)
                    } else {
                        Text("Selecciona una versión").tag(-1)
                        ForEach(Array(viewModel.versions.enumerated()), id: \.offset) { index, version in
                            Text(version.displayName).tag(index)
                        }
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity)
                .disabled(viewModel.isLoadingVersions || viewModel.versions.isEmpty)
                
                Button(action: {
                    viewModel.loadVersions()
                }) {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(viewModel.isLoadingVersions)
            }
            
            if let version = viewModel.selectedVersion {
                VersionInfoView(version: version)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

struct VersionInfoView: View {
    let version: MacOSVersion
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Versión: \(version.version)")
            Text("Build: \(version.build)")
            Text("Tamaño: \(version.size)")
            Text("Product ID: \(version.productID)")
        }
        .font(.system(size: 11))
        .foregroundColor(.secondary)
        .padding(.top, 4)
    }
}

struct USBSelectionView: View {
    @ObservedObject var viewModel: MacRufusViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("2. Seleccionar USB")
                .font(.headline)
            
            HStack {
                Picker("USB", selection: $viewModel.selectedUSBIndex) {
                    Text("Selecciona una USB").tag(-1)
                    ForEach(Array(viewModel.usbVolumes.enumerated()), id: \.offset) { index, usb in
                        Text("\(usb.name) (\(usb.mountPoint))").tag(index)
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity)
                .disabled(viewModel.usbVolumes.isEmpty)
                
                Button(action: {
                    viewModel.loadUSBVolumes()
                }) {
                    Image(systemName: "arrow.clockwise")
                }
            }
            
            if viewModel.usbVolumes.isEmpty {
                Text("No se encontraron USBs. Conecta una USB y haz clic en actualizar.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

struct ActionButtonView: View {
    @ObservedObject var viewModel: MacRufusViewModel
    
    var body: some View {
        Button(action: {
            viewModel.createUSB()
        }) {
            HStack {
                if viewModel.isCreatingUSB {
                    ProgressView()
                        .scaleEffect(0.7)
                        .frame(width: 16, height: 16)
                }
                Text(viewModel.isCreatingUSB ? "Creando USB..." : "Crear USB de Instalación")
            }
            .frame(maxWidth: .infinity)
            .padding()
        }
        .buttonStyle(.borderedProminent)
        .disabled(!viewModel.canCreateUSB || viewModel.isCreatingUSB)
        .controlSize(.large)
    }
}

struct LogView: View {
    @ObservedObject var viewModel: MacRufusViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Log")
                .font(.headline)
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(viewModel.logMessages.indices, id: \.self) { index in
                            Text(viewModel.logMessages[index])
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(colorForLogLevel(viewModel.logLevels[index]))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(index)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 200)
                .background(Color(NSColor.textBackgroundColor))
                .cornerRadius(6)
                .onChange(of: viewModel.logMessages.count) { _ in
                    if let lastIndex = viewModel.logMessages.indices.last {
                        withAnimation {
                            proxy.scrollTo(lastIndex, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
    
    private func colorForLogLevel(_ level: LogLevel) -> Color {
        switch level {
        case .info: return .primary
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }
}

#Preview {
    ContentView()
}
