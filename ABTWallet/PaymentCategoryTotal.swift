import Foundation

struct CategoryTotal: Identifiable {
    let category: PaymentCategory
    let total: Double

    var id: String { category.id }
}
