import SwiftUI

struct CategoriesView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Category?
    @State private var deleting: Category?
    @State private var adding = false
    var body: some View {
        NavigationStack {
            List {
                ForEach([false, true], id: \.self) { income in
                    Section(income ? "Income" : "Expenses") {
                        ForEach(vm.state.categories.filter { $0.isIncome == income }) { category in
                            Button { editing = category } label: {
                                HStack(spacing: 12) {
                                    SubtleIcon(symbol: category.symbol, hex: category.colorHex)
                                    Text(category.name).foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                    Image(systemName: "pencil").font(.system(size: 12)).foregroundStyle(Theme.textTertiary)
                                }.padding(.vertical, 4)
                            }.swipeActions { Button("Delete", role: .destructive) { deleting = category } }
                        }
                    }
                }
                Button { adding = true } label: { Label("Add category", systemImage: "plus") }.foregroundStyle(Theme.accent)
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle("Categories").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(Theme.accent).preferredColorScheme(.dark)
            .sheet(isPresented: $adding) { CategoryEditor().environmentObject(vm) }
            .sheet(item: $editing) { CategoryEditor(category: $0).environmentObject(vm) }
            .alert("Delete category?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                Button("Cancel", role: .cancel) { deleting = nil }
                Button("Delete", role: .destructive) { if let deleting { vm.deleteCategory(id: deleting.id) }; deleting = nil }
            } message: { Text("Existing transactions will be kept as Uncategorized. Their amounts and balances will not change.") }
    }
}

private struct CategoryEditor: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let category: Category?
    @State private var name: String
    @State private var income: Bool
    @State private var symbol: String
    @State private var color: String
    private let symbols = ["tag.fill", "cart.fill", "fork.knife", "car.fill", "house.fill", "bolt.fill", "heart.fill", "airplane", "gift.fill", "briefcase.fill", "banknote.fill", "gamecontroller.fill"]
    private let colors = ["#B9F36B", "#7CDCC8", "#8EABFF", "#F4C887", "#B6A1F1", "#F298AD"]
    init(category: Category? = nil) {
        self.category = category
        _name = State(initialValue: category?.name ?? "")
        _income = State(initialValue: category?.isIncome ?? false)
        _symbol = State(initialValue: category?.symbol ?? "tag.fill")
        _color = State(initialValue: category?.colorHex ?? "#B9F36B")
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Category") {
                    TextField("Name", text: $name)
                    Toggle("Income category", isOn: $income).disabled(category != nil)
                }
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(symbols, id: \.self) { item in
                            Button { symbol = item } label: {
                                Image(systemName: item).frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(symbol == item ? Theme.bg0 : Theme.textPrimary)
                                    .background(symbol == item ? Color(hex: color) : .clear, in: RoundedRectangle(cornerRadius: 12))
                            }.buttonStyle(.plain).accessibilityLabel(item).accessibilityAddTraits(symbol == item ? .isSelected : [])
                        }
                    }
                }
                Section("Color") {
                    HStack {
                        ForEach(colors, id: \.self) { item in
                            Button { color = item } label: {
                                Circle().fill(Color(hex: item)).frame(width: 30, height: 30)
                                    .overlay { if color == item { Image(systemName: "checkmark").foregroundStyle(Theme.bg0).font(.system(size: 12, weight: .bold)) } }
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }.buttonStyle(.plain).accessibilityLabel("Color \(item)").accessibilityAddTraits(color == item ? .isSelected : [])
                        }
                    }
                }
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle(category == nil ? "New category" : "Edit category").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save") {
                        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if var category { category.name = clean; category.symbol = symbol; category.colorHex = color; vm.updateCategory(category) }
                        else { vm.addCategory(name: clean, symbol: symbol, colorHex: color, isIncome: income) }
                        Haptics.success(); dismiss()
                    }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
                }
        }.tint(Theme.accent).preferredColorScheme(.dark)
    }
}
