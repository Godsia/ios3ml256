//
// HistoryView.swift
// MortgageMLCalculator
//
// Created by Tengis Angrikov on 30.01.2026.
//

import SwiftUI

/// Представление для отображения истории расчетов
struct HistoryView: View {
    @ObservedObject var historyManager = HistoryManager.shared
    @Environment(\.dismiss) var dismiss
    
    private var priceFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "₽"
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.groupingSeparator = " "
        return formatter
    }
    
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter
    }
    
    var body: some View {
        NavigationView {
            List {
                if historyManager.history.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("История расчетов пуста")
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else {
                    ForEach(historyManager.history) { calculation in
                        HistoryRow(calculation: calculation, formatter: priceFormatter, dateFormatter: dateFormatter)
                    }
                    .onDelete(perform: deleteCalculations)
                }
            }
            .navigationTitle("История расчетов")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !historyManager.history.isEmpty {
                        Button("Очистить") {
                            historyManager.clearHistory()
                        }
                        .foregroundColor(.red)
                    }
                }
            }
        }
    }
    
    private func deleteCalculations(at offsets: IndexSet) {
        for index in offsets {
            historyManager.deleteCalculation(historyManager.history[index])
        }
    }
}

/// Строка истории расчета
struct HistoryRow: View {
    let calculation: CalculationHistory
    let formatter: NumberFormatter
    let dateFormatter: DateFormatter
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(dateFormatter.string(from: calculation.date))
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(formatter.string(from: NSNumber(value: calculation.predictedPrice)) ?? "")
                    .font(.headline)
                    .foregroundColor(.blue)
            }
            
            HStack {
                Text("\(calculation.area) м² • \(calculation.rooms) комн.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Text(formatter.string(from: NSNumber(value: calculation.monthlyPayment)) ?? "")
                    .font(.subheadline)
                    .foregroundColor(.green)
            }
            
            if calculation.balcony != "0" || calculation.renovation != "0" {
                HStack {
                    if calculation.balcony != "0" {
                        Label("Балкон: \(calculation.balcony)", systemImage: "house.lodge")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if calculation.renovation != "0" {
                        let renovationText = getRenovationText(calculation.renovation)
                        Label("Ремонт: \(renovationText)", systemImage: "paintbrush")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func getRenovationText(_ value: String) -> String {
        switch value {
        case "0": return "Без ремонта"
        case "1": return "Косметический"
        case "2": return "Капитальный"
        case "3": return "Евроремонт"
        default: return value
        }
    }
}

// MARK: - Preview
struct HistoryView_Previews: PreviewProvider {
    static var previews: some View {
        HistoryView()
    }
}

