//
//  ContentView.swift
//  game
//
//  Created by gayeugur on 14.10.2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var state
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [Route] = []
    @State private var showParent = false

    var body: some View {
        ZStack {
            if state.data.hasCompletedSetup && state.needsProfilePicker {
                ProfilePickerView(onParentTap: { showParent = true })
                    .transition(.opacity)
            } else if state.data.hasCompletedSetup {
                NavigationStack(path: $path) {
                    HomeView(onParentTap: { showParent = true })
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .game(let game): GameContainer(game: game)
                            case .collection: CollectionView()
                            case .adventure: AdventureView()
                            }
                        }
                }

                if state.isLocked && !state.isParentMode {
                    TimeUpView(isBedtime: state.isBedtime, onParentTap: { showParent = true })
                        .transition(.opacity)
                        .zIndex(1)
                }
            } else {
                WelcomeView()
            }
        }
        .animation(.easeInOut(duration: 0.4), value: state.isLocked)
        .animation(.easeInOut(duration: 0.3), value: state.needsProfilePicker)
        .onChange(of: state.child.id) { _, _ in path = [] }
        .fullScreenCover(isPresented: $showParent) {
            ParentFlowView()
        }
        .onChange(of: state.isLocked) { _, isLocked in
            if isLocked { path = [] }
        }
        .task(id: scenePhase) {
            // Uygulama ekrandayken her saniye kontrol edilir; süre sadece oyun içindeyken azalır.
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                state.tick()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
