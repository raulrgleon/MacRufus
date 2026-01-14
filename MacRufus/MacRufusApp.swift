//
//  MacRufusApp.swift
//  MacRufus
//
//  Created for MacRufus
//

import SwiftUI

@main
struct MacRufusApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 700)
        }
        .windowStyle(.automatic)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
