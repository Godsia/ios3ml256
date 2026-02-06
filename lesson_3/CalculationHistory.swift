//
// CalculationHistory.swift
// MortgageMLCalculator
//
// Created by Tengis Angrikov on 30.01.2026.
//

import Foundation
import Combine

/// Модель для хранения истории расчетов
struct CalculationHistory: Codable, Identifiable {
    let id: UUID
    let date: Date
    let area: String
    let rooms: String
    let bathrooms: String
    let garage: String
    let distance: String
    let floor: String
    let buildYear: String
    let balcony: String
    let renovation: String
    let predictedPrice: Double
    let monthlyPayment: Double
    let downPayment: Double
    let loanTerm: Double
    let interestRate: Double
    
    init(
        area: String,
        rooms: String,
        bathrooms: String,
        garage: String,
        distance: String,
        floor: String,
        buildYear: String,
        balcony: String,
        renovation: String,
        predictedPrice: Double,
        monthlyPayment: Double,
        downPayment: Double,
        loanTerm: Double,
        interestRate: Double
    ) {
        self.id = UUID()
        self.date = Date()
        self.area = area
        self.rooms = rooms
        self.bathrooms = bathrooms
        self.garage = garage
        self.distance = distance
        self.floor = floor
        self.buildYear = buildYear
        self.balcony = balcony
        self.renovation = renovation
        self.predictedPrice = predictedPrice
        self.monthlyPayment = monthlyPayment
        self.downPayment = downPayment
        self.loanTerm = loanTerm
        self.interestRate = interestRate
    }
}

/// Менеджер для работы с историей расчетов в UserDefaults
class HistoryManager: ObservableObject {
    static let shared = HistoryManager()
    private let key = "calculationHistory"
    
    @Published var history: [CalculationHistory] = []
    
    private init() {
        loadHistory()
        printHistoryToConsole() // Выводим историю при загрузке
    }
    
    /// Сохранить расчет в историю
    func saveCalculation(_ calculation: CalculationHistory) {
        history.insert(calculation, at: 0) // Добавляем в начало
        // Ограничиваем историю 50 записями
        if history.count > 50 {
            history = Array(history.prefix(50))
        }
        saveHistory()
    }
    
    /// Удалить расчет из истории
    func deleteCalculation(_ calculation: CalculationHistory) {
        history.removeAll { $0.id == calculation.id }
        saveHistory()
    }
    
    /// Очистить всю историю
    func clearHistory() {
        history.removeAll()
        saveHistory()
    }
    
    /// Загрузить историю из UserDefaults
    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([CalculationHistory].self, from: data) else {
            history = []
            return
        }
        history = decoded
    }
    
    /// Сохранить историю в UserDefaults
    private func saveHistory() {
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: key)
            printHistoryToConsole() // Выводим в консоль при каждом сохранении
        }
    }
    
    /// Вывести историю в консоль в формате JSON
    func printHistoryToConsole() {
        if let data = UserDefaults.standard.data(forKey: key),
           let jsonString = String(data: data, encoding: .utf8) {
            print("\n=== UserDefaults: calculationHistory ===")
            print(jsonString)
            print("=========================================\n")
        } else {
            print("\n=== UserDefaults: calculationHistory ===")
            print("[]")
            print("=========================================\n")
        }
    }
}

