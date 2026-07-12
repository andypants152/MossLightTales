//
//  MossLightTalesApp.swift
//  MossLightTales
//
//  Created by Andy Meyer on 7/12/26.
//

import SwiftUI

@main
struct MossLightTalesApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea()
#if os(macOS)
                .frame(minWidth: 960, minHeight: 600)
#endif
        }
    }
}
