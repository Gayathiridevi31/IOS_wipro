import Foundation
import Observation

struct MonthlyBillSummary {
    var milkQuantity = 0
    var newspaperQuantity = 0
    var milkAmount = 0.0
    var newspaperAmount = 0.0
    var skippedDays = 0

    var totalAmount: Double { milkAmount + newspaperAmount }
}

@MainActor
@Observable
class MonthlyBillViewModel {
    var selectedMonth = Date()

    func recordsForSelectedMonth(_ deliveries: [Delivery]) -> [Delivery] {
        let calendar = Calendar.current
        guard let interval = calendar.dateInterval(of: .month, for: selectedMonth) else { return [] }
        return deliveries
            .filter { $0.date >= interval.start && $0.date < interval.end }
            .sorted { $0.date > $1.date }
    }

    func calculateBill(deliveries: [Delivery]) -> MonthlyBillSummary {
        let monthlyRecords = recordsForSelectedMonth(deliveries)
        var summary = MonthlyBillSummary()

        // A skipped day is counted once even if both milk and newspaper were skipped.
        summary.skippedDays = Set(monthlyRecords
            .filter { $0.status == DeliveryStatus.skipped.rawValue }
            .map { Calendar.current.startOfDay(for: $0.date) }).count

        for delivery in monthlyRecords where delivery.status == DeliveryStatus.delivered.rawValue {
            let amount = Double(delivery.quantity) * delivery.rate
            switch delivery.item {
            case DeliveryItem.milk.rawValue:
                summary.milkQuantity += delivery.quantity
                summary.milkAmount += amount
            case DeliveryItem.newspaper.rawValue:
                summary.newspaperQuantity += delivery.quantity
                summary.newspaperAmount += amount
            default:
                break
            }
        }
        return summary
    }
}
