import SwiftUI
import SwiftData

struct DeliveryListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Delivery.date, order: .reverse) private var deliveries: [Delivery]
    @State private var viewModel = DeliveryListViewModel()
    @State private var deleteViewModel = DeleteDeliveryViewModel()
    @State private var deliveryToDelete: Delivery?

    private var userDeliveries: [Delivery] {
        guard let email = AccountSession.shared.email else { return [] }
        return deliveries.filter { $0.ownerEmail?.lowercased() == email.lowercased() }
    }

    var body: some View {
        List {
            if userDeliveries.isEmpty {
                ContentUnavailableView(
                    "No Deliveries Found",
                    systemImage: "shippingbox",
                    description: Text("Your delivery records will appear here. Tap Add Delivery on the dashboard to record one.")
                )
            } else {
                ForEach(viewModel.sortDeliveries(userDeliveries), id: \.id) { delivery in
                    NavigationLink {
                        DeliveryDetailsView(delivery: delivery)
                    } label: {
                        DeliveryRowView(delivery: delivery)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            deliveryToDelete = delivery
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Delivery List")
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog(
            "Delete this delivery record?",
            isPresented: Binding(
                get: { deliveryToDelete != nil },
                set: { if !$0 { deliveryToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                guard let record = deliveryToDelete else { return }
                if !deleteViewModel.deleteDelivery(delivery: record, context: modelContext) {
                    // The alert below displays the persistence error.
                }
                deliveryToDelete = nil
            }
            Button("Cancel", role: .cancel) { deliveryToDelete = nil }
        } message: {
            Text("This action cannot be undone.")
        }
        .alert(
            "Unable to Delete",
            isPresented: Binding(
                get: { !deleteViewModel.errorMessage.isEmpty },
                set: { if !$0 { deleteViewModel.errorMessage = "" } }
            )
        ) {
            Button("OK") { deleteViewModel.errorMessage = "" }
        } message: {
            Text(deleteViewModel.errorMessage)
        }
    }
}
