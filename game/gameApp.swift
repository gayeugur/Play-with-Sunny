//
//  gameApp.swift
//  game
//
//  Created by gayeugur on 14.10.2026.
//

import SwiftUI

@main
struct gameApp: App {
    @State private var state = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(state)
                .fontDesign(.rounded)
                .tint(Tint.sky.color)
                .preferredColorScheme(.light)
        }
    }
}
