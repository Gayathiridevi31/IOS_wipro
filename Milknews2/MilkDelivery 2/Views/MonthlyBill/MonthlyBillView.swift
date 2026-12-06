
import SwiftUI
import SwiftData

struct MonthlyBillView: View {

    @Query private var deliveries: [Delivery]

    private var userDeliveries: [Delivery] {
        guard let email = AccountSession.shared.email else { return [] }
        return deliveries.filter { $0.ownerEmail?.lowercased() == email.lowercased() }
    }

    @State private var viewModel = MonthlyBillViewModel()

    private var monthlyRecords: [Delivery] {
        viewModel.recordsForSelectedMonth(userDeliveries)
    }

    private var summary: MonthlyBillSummary {
        viewModel.calculateBill(deliveries: userDeliveries)
    }

    var body: some View {

        ScrollView {

            VStack(spacing: 20) {

                VStack(alignment: .leading, spacing: 12) {

                    Text("Select Billing Month")
                        .font(.headline)

                    DatePicker(
                        "Month",
                        selection: $viewModel.selectedMonth,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)

                    Text(
                        viewModel.selectedMonth.formatted(
                            .dateTime.month(.wide).year()
                        )
                    )
                    .font(.title2)
                    .fontWeight(.bold)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(spacing: 8) {

                    Text("Total Payable Amount")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.8))

                    Text(
                        summary.totalAmount.formatted(
                            .currency(code: "INR")
                                .locale(Locale(identifier: "en_IN"))
                        )
                    )
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(25)
                .background(Color.blue)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 16) {

                    Text("Bill Breakdown")
                        .font(.headline)

                    billRow(
                        title: "Milk Quantity",
                        value: "\(summary.milkQuantity)"
                    )

                    Divider()

                    billRow(
                        title: "Milk Charges",
                        value: formatAmount(summary.milkAmount)
                    )

                    Divider()

                    billRow(
                        title: "Newspaper Quantity",
                        value: "\(summary.newspaperQuantity)"
                    )

                    Divider()

                    billRow(
                        title: "Newspaper Charges",
                        value: formatAmount(summary.newspaperAmount)
                    )

                    Divider()

                    billRow(
                        title: "Skipped Days",
                        value: "\(summary.skippedDays)"
                    )

                    Divider()

                    billRow(
                        title: "Total Payable",
                        value: formatAmount(summary.totalAmount),
                        isBold: true
                    )
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Delivery Records for Selected Month")
                        .font(.headline)
                    if monthlyRecords.isEmpty {
                        ContentUnavailableView(
                            "No Records This Month",
                            systemImage: "calendar",
                            description: Text("Add deliveries to see them in this monthly bill.")
                        )
                    } else {
                        ForEach(monthlyRecords) { delivery in
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: delivery.item == DeliveryItem.milk.rawValue ? "drop.fill" : "newspaper.fill")
                                    .foregroundStyle(delivery.item == DeliveryItem.milk.rawValue ? .blue : .orange)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(delivery.item).fontWeight(.semibold)
                                    Text(delivery.date.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption).foregroundStyle(.secondary)
                                    Text("Qty: \(delivery.quantity) × \(formatAmount(delivery.rate))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(formatAmount(delivery.totalAmount)).fontWeight(.semibold)
                                    Text(delivery.status)
                                        .font(.caption)
                                        .foregroundStyle(delivery.status == DeliveryStatus.delivered.rawValue ? .green : .orange)
                                }
                            }
                            .padding(.vertical, 6)
                            if delivery.id != monthlyRecords.last?.id { Divider() }
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding()
        }
        .navigationTitle("Monthly Bill")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func billRow(
        title: String,
        value: String,
        isBold: Bool = false
    ) -> some View {

        HStack {

            Text(title)
                .fontWeight(isBold ? .bold : .regular)

            Spacer()

            Text(value)
                .fontWeight(isBold ? .bold : .medium)
        }
    }

    private func formatAmount(_ amount: Double) -> String {

        amount.formatted(
            .currency(code: "INR")
                .locale(Locale(identifier: "en_IN"))
        )
    }
}

