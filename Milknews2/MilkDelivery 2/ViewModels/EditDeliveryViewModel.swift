
import Foundation
import SwiftData
import Observation

@MainActor
@Observable
class EditDeliveryViewModel {

    var date: Date
    var item: String
    var quantity: Int
    var rate: String
    var status: String
    var notes: String

    var errorMessage = ""

    private var delivery: Delivery

    init(delivery: Delivery) {
        self.delivery = delivery
        self.date = delivery.date
        self.item = delivery.item
        self.quantity = delivery.quantity
        self.rate = String(delivery.rate)
        self.status = delivery.status
        self.notes = delivery.notes
    }

    func updateDelivery(context: ModelContext) -> Bool {

        guard quantity > 0 else {
            errorMessage = "Quantity must be greater than zero"
            return false
        }

        let normalizedRate = rate.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard let deliveryRate = Double(normalizedRate), deliveryRate.isFinite, deliveryRate > 0 else {
            errorMessage = "Enter a valid rate"
            return false
        }

        guard DeliveryItem(rawValue: item) != nil else {
            errorMessage = "Please select Milk or Newspaper"
            return false
        }
        guard DeliveryStatus(rawValue: status) != nil else {
            errorMessage = "Please select a valid delivery status"
            return false
        }

        let oldValues = (delivery.date, delivery.item, delivery.quantity, delivery.rate, delivery.status, delivery.notes)
        delivery.date = date
        delivery.item = item
        delivery.quantity = quantity
        delivery.rate = deliveryRate
        delivery.status = status
        delivery.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            try context.save()
            return true
        } catch {
            delivery.date = oldValues.0
            delivery.item = oldValues.1
            delivery.quantity = oldValues.2
            delivery.rate = oldValues.3
            delivery.status = oldValues.4
            delivery.notes = oldValues.5
            errorMessage = "Unable to update delivery. Please try again. \(error.localizedDescription)"
            return false
        }
    }
}

