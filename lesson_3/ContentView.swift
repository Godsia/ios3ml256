//
// ContentView.swift
// MortgageMLCalculator
//
// Created by Tengis Angrikov on 30.01.2026.
//

import SwiftUI
import CoreML

struct ContentView: View {
    // MARK: - Входные параметры недвижимости
    @State var area: String = "75"
    @State var rooms: String = "3"
    @State var bathrooms: String = "2"
    @State var garage: String = "1"
    @State var distance: String = "2.5"
    @State var floor: String = "5"
    @State var buildYear: String = "2010"
    @State var balcony: String = "1"
    @State var renovation: String = "0"
    
    // MARK: - Результаты
    @State private var predictedPrice: Double?
    @State private var monthlyPayment: Double?
    @State private var isCalculating = false
    @State private var errorMessage: String?
    
    // MARK: - Настройки ипотеки
    @State private var loanTerm: Double = 20
    @State private var downPayment: Double = 20
    @State private var interestRate: Double = 7.5
    
    // MARK: - Дебаунсер (отложенный расчет)
    @State private var calculationWorkItem: DispatchWorkItem?
    
    // MARK: - История
    @ObservedObject private var historyManager = HistoryManager.shared
    @State private var showSaveConfirmation = false
    
    var body: some View {
        NavigationView {
            Form {
                // MARK: - Секция 1: Параметры недвижимости
                Section(header: Text("Характеристики недвижимости")) {
                    ParameterRow(title: "Площадь (м²)", value: $area, unit: "м²")
                        .onChange(of: area) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Комнаты", value: $rooms, unit: "шт.")
                        .onChange(of: rooms) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Санузлы", value: $bathrooms, unit: "шт.")
                        .onChange(of: bathrooms) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Парковочные места", value: $garage, unit: "шт.")
                        .onChange(of: garage) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Расстояние до центра", value: $distance, unit: "км")
                        .onChange(of: distance) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Этаж", value: $floor, unit: "эт.")
                        .onChange(of: floor) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Год постройки", value: $buildYear, unit: "год")
                        .onChange(of: buildYear) { _, _ in debouncedCalculate() }
                    
                    ParameterRow(title: "Балкон", value: $balcony, unit: "шт.")
                        .onChange(of: balcony) { _, _ in debouncedCalculate() }
                    
                    // Уровень ремонта: 0 - без ремонта, 1 - косметический, 2 - капитальный, 3 - евроремонт
                    HStack {
                        Text("Ремонт")
                        Spacer()
                        Picker("", selection: $renovation) {
                            Text("Без ремонта").tag("0")
                            Text("Косметический").tag("1")
                            Text("Капитальный").tag("2")
                            Text("Евроремонт").tag("3")
                        }
                        .pickerStyle(.menu)
                        .onChange(of: renovation) { _, _ in debouncedCalculate() }
                    }
                }
                
                // MARK: - Секция 2: Условия ипотеки
                Section(header: Text("Условия ипотеки")) {
                    VStack(alignment: .leading) {
                        Text("Первоначальный взнос: \(Int(downPayment))%")
                        Slider(value: $downPayment, in: 10...50, step: 5)
                            .onChange(of: downPayment) { _, _ in recalculateMortgageOnly() }
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Срок кредита: \(Int(loanTerm)) лет")
                        Slider(value: $loanTerm, in: 5...30, step: 1)
                            .onChange(of: loanTerm) { _, _ in recalculateMortgageOnly() }
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Процентная ставка: \(interestRate, specifier: "%.1f")%")
                        Slider(value: $interestRate, in: 3...15, step: 0.1)
                            .onChange(of: interestRate) { _, _ in recalculateMortgageOnly() }
                    }
                }
                
                // MARK: - Секция 3: Результаты
                Section(header: Text("Результаты расчета")) {
                    if isCalculating {
                        HStack {
                            ProgressView()
                            Text("Рассчитываем...")
                                .foregroundColor(.gray)
                        }
                    } else if let error = errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                    } else if let price = predictedPrice {
                        PredictionResultView(
                            price: price,
                            monthlyPayment: monthlyPayment,
                            downPayment: downPayment,
                            loanTerm: loanTerm,
                            interestRate: interestRate
                        )
                    } else {
                        Text("Введите параметры для расчета")
                            .foregroundColor(.gray)
                    }
                }
            }
            .navigationTitle("Ипотечный калькулятор")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: HistoryView()) {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath")
                            if historyManager.history.count > 0 {
                                Text("(\(historyManager.history.count))")
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if predictedPrice != nil && monthlyPayment != nil {
                    Button(action: saveToHistory) {
                        HStack {
                            Image(systemName: showSaveConfirmation ? "checkmark.circle.fill" : "square.and.arrow.down")
                            Text(showSaveConfirmation ? "Сохранено!" : "Сохранить в историю")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(showSaveConfirmation ? Color.green : Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .padding()
                }
            }
        }
        .onAppear {
            debouncedCalculate() // Автоматический расчет при старте
            historyManager.printHistoryToConsole() // Выводим историю в консоль при старте
        }
        .onAppear {
            // Подавляем предупреждения о constraints (известная проблема iOS)
            UserDefaults.standard.set(false, forKey: "_UIConstraintBasedLayoutLogUnsatisfiable")
        }
    }
    
    // MARK: - Дебаунсированный расчет (0.5 сек задержки)
    func debouncedCalculate() {
        calculationWorkItem?.cancel() // Отменяем предыдущий
        let workItem = DispatchWorkItem {
            self.calculateFull()
        }
        calculationWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: workItem)
    }
    
    // MARK: - Полный расчет (ML + ипотека)
    func calculateFull() {
        let validation = validateInput()
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            predictedPrice = nil
            return
        }
        
        errorMessage = nil
        isCalculating = true
        
        // Выполняем в фоновом потоке
        DispatchQueue.global(qos: .userInitiated).async {
            let price = predictHousePrice()
            let payment = calculateMonthlyPayment(
                price: price,
                downPaymentPercent: downPayment,
                loanTerm: loanTerm,
                interestRate: interestRate
            )
            
            DispatchQueue.main.async {
                self.predictedPrice = price
                self.monthlyPayment = payment
                self.isCalculating = false
            }
        }
    }
    
    // MARK: - Сохранение в историю
    func saveToHistory() {
        guard let price = predictedPrice,
              let payment = monthlyPayment else {
            return
        }
        
        let calculation = CalculationHistory(
            area: area,
            rooms: rooms,
            bathrooms: bathrooms,
            garage: garage,
            distance: distance,
            floor: floor,
            buildYear: buildYear,
            balcony: balcony,
            renovation: renovation,
            predictedPrice: price,
            monthlyPayment: payment,
            downPayment: downPayment,
            loanTerm: loanTerm,
            interestRate: interestRate
        )
        
        historyManager.saveCalculation(calculation)
        
        // Показываем подтверждение
        showSaveConfirmation = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showSaveConfirmation = false
        }
    }
    
    // MARK: - Пересчет только ипотеки (быстро, без ML)
    func recalculateMortgageOnly() {
        guard let price = predictedPrice else {
            debouncedCalculate()
            return
        }
        
        monthlyPayment = calculateMonthlyPayment(
            price: price,
            downPaymentPercent: downPayment,
            loanTerm: loanTerm,
            interestRate: interestRate
        )
    }
}

// MARK: - Preview
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
