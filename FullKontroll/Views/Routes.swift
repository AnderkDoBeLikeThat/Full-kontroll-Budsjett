import SwiftUI

enum Route: Hashable {
    case folder(StoreType, UUID?)
    case shop(String, UUID?)
    case receipt(UUID)
    case product(UUID)
    case group(String, Period?, UUID?)
    case project(UUID)
    case area(Catalog.Area, Period?, UUID?)
    case unsorted, payslips
    case economy, budget, recurring, goals, shopping, prices, settings, months, household
    case meals, mealCalendar, recipes, meal(UUID), mealStats(String)
}

extension View {
    func routes() -> some View {
        navigationDestination(for: Route.self) { r in
            switch r {
            case .folder(let t, let p): FolderView(type: t, project: p)
            case .shop(let s, let p): ShopView(name: s, project: p)
            case .receipt(let id): ReceiptDetail(id: id)
            case .product(let id): ProductDetail(id: id)
            case .group(let g, let p, let pr): GroupDetail(name: g, period: p, project: pr)
            case .project(let id): ProjectDetail(id: id)
            case .area(let a, let p, let pr): AreaDetail(area: a, period: p, project: pr)
            case .unsorted: UnsortedView()
            case .payslips: PayslipsView()
            case .economy: EconomyView()
            case .budget: BudgetView()
            case .recurring: RecurringView()
            case .goals: GoalsView()
            case .shopping: ShoppingView()
            case .prices: PricesView()
            case .settings: SettingsView()
            case .months: MonthsView()
            case .household: HouseholdView()
            case .meals: WeekView()
            case .mealCalendar: MealCalendar()
            case .recipes: RecipesView()
            case .meal(let id): MealScreen(id: id)
            case .mealStats(let key): MealStats(key: key)
            }
        }
    }
}
