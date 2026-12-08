import SwiftUI
import Charts

struct SpendPoint: Identifiable {
    var id: Date { day }
    let day: Date
    let value: Double
}
struct CategorySlice: Identifiable {
    let id: String
    let name: String
    let value: Double
    let color: Color
    init(id: String? = nil, name: String, value: Double, color: Color) {
        self.id = id ?? name
        self.name = name
        self.value = value
        self.color = color
    }
}

struct PremiumLineChart: View {
    let title: String
    let points: [SpendPoint]
    let accent: Color
    var currencyCode = "EUR"
    var subtitle = "Last 14 days"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Pill(text: currencyCode)
                }
                Chart(points) { point in
                    AreaMark(x: .value("Date", point.day), y: .value("Amount", revealed || reduceMotion ? point.value : 0))
                        .foregroundStyle(LinearGradient(colors: [accent.opacity(0.22), accent.opacity(0)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Date", point.day), y: .value("Amount", revealed || reduceMotion ? point.value : 0))
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .foregroundStyle(accent)
                    if points.count == 1 {
                        PointMark(x: .value("Date", point.day), y: .value("Amount", revealed || reduceMotion ? point.value : 0)).foregroundStyle(accent)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day()).foregroundStyle(Theme.textTertiary)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine(stroke: StrokeStyle(dash: [3, 5])).foregroundStyle(Theme.stroke)
                        AxisValueLabel().foregroundStyle(Theme.textTertiary)
                    }
                }
                .frame(height: 170)
                .chartXScale(range: .plotDimension(padding: 18))
                .padding(.top, 6)
                Text(subtitle).font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.textSecondary)
            }
        }
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.8)) { revealed = true } }
    }
}

struct PremiumDonutChart: View {
    let title: String
    let slices: [CategorySlice]
    var subtitle = "This month"
    var currencyCode = "EUR"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false
    private var total: Double { slices.reduce(0) { $0 + max(0, $1.value) } }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 22) {
                Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 28) { ring; legend.frame(minWidth: 110) }
                    VStack(spacing: 26) { ring; legend }
                }
                Text(subtitle).font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.textSecondary)
            }
        }
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.8)) { revealed = true } }
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Theme.stroke, lineWidth: 13)
            ForEach(slices.indices, id: \.self) { index in
                let start = total > 0 ? slices.prefix(index).reduce(0) { $0 + $1.value } / total : 0
                let end = total > 0 ? start + slices[index].value / total : 0
                Circle().trim(from: start, to: max(start, end - (slices.count > 1 ? min(0.012, (end - start) / 4) : 0)))
                    .stroke(slices[index].color, style: StrokeStyle(lineWidth: 13, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 6) {
                Text("TOTAL SPENT").font(.system(size: 8, weight: .bold)).tracking(1)
                    .foregroundStyle(Theme.textTertiary)
                Text(Fmt.money(Decimal(total), code: currencyCode))
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                    .minimumScaleFactor(0.5).lineLimit(1).padding(.horizontal, 12)
            }
        }
        .frame(width: 136, height: 136)
        .scaleEffect(revealed || reduceMotion ? 1 : 0.9)
        .opacity(revealed || reduceMotion ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Total spent, \(Fmt.money(Decimal(total), code: currencyCode))")
    }
    private var legend: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(slices) { slice in
                HStack(spacing: 8) {
                    Circle().fill(slice.color).frame(width: 6, height: 6)
                    Text(slice.name).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.textSecondary)
                    Spacer(minLength: 4)
                    Text(total > 0 ? "\(Int((slice.value / total * 100).rounded()))%" : "0%")
                        .font(.system(size: 12, weight: .semibold)).monospacedDigit().foregroundStyle(Theme.textPrimary)
                }.accessibilityElement(children: .combine)
            }
        }
    }
}
