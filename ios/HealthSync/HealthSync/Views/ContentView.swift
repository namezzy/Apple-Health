import SwiftUI

struct ContentView: View {
    @EnvironmentObject var apiService: APIService
    @State private var showLogin = false

    var body: some View {
        Group {
            if apiService.isAuthenticated {
                TabView {
                    DashboardView()
                        .tabItem {
                            Label("Dashboard", systemImage: "heart.text.square")
                        }

                    DataBrowserView()
                        .tabItem {
                            Label("Data", systemImage: "list.bullet.rectangle")
                        }

                    SettingsView()
                        .tabItem {
                            Label("Settings", systemImage: "gearshape")
                        }
                }
            } else {
                LoginView()
            }
        }
    }
}
