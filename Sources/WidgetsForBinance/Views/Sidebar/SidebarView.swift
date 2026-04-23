import SwiftUI

struct SidebarView: View {
    @Binding var selection: SidebarDestination?

    var body: some View {
        List(selection: $selection) {
            Section("Widgets") {
                sidebarLink(.watchlist)
                sidebarLink(.portfolio)
                sidebarLink(.menuBar)
                sidebarLink(.extraBar)
            }

            Section("System") {
                sidebarLink(.subscription)
                sidebarLink(.settings)
                sidebarLink(.about)
            }
        }
        .navigationTitle("Widgets")
        .listStyle(.sidebar)
    }

    private func sidebarLink(_ destination: SidebarDestination) -> some View {
        Label(destination.title, systemImage: destination.systemImage)
            .tag(Optional(destination))
    }
}
