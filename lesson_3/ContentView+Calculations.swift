//
// ContentView+Calculations.swift
// MortgageMLCalculator
//
// Created by Tengis Angrikov on 30.01.2026.
//

import Foundation
import CoreML

// MARK: - Расширение с бизнес-логикой
extension ContentView {
    // MARK: - ML Предсказание цены
    func predictHousePrice() -> Double {
        do {
            // 1. Конфигурация модели (использовать все ресурсы)
            let config = MLModelConfiguration()
            config.computeUnits = .all // CPU + GPU + Neural Engine
            
            // 2. Создаем экземпляр модели
            let model = try HousePricePredictor(configuration: config)
            
            // 3. Парсинг входных данных
            guard let areaValue = Double(area),
                  let roomsValue = Double(rooms),
                  let bathroomsValue = Double(bathrooms),
                  let garageValue = Double(garage),
                  let distanceValue = Double(distance),
                  let floorValue = Double(floor),
                  let buildYearValue = Double(buildYear) else {
                return calculateFallbackPrice()
            }
            
            // 4. Создаем вход для модели (Int64 как требует модель)
            // Примечание: если модель не поддерживает balcony и renovation, они будут использованы в fallback
            let input = HousePricePredictorInput(
                area: Int64(areaValue),
                total_rooms: Int64(roomsValue),
                bathrooms: Int64(bathroomsValue),
                garage_spaces: Int64(garageValue),
                distance_to_center: distanceValue,
                floor: Int64(floorValue),
                build_year: Int64(buildYearValue)
            )
            
            // 5. Предсказание
            let prediction = try model.prediction(input: input)
            var basePrice = prediction.price
            
            // 6. Применяем дополнительные факторы (balcony и renovation), если модель их не учитывает
            // Эти параметры добавляются к базовой цене
            if let balconyValue = Double(balcony), balconyValue > 0 {
                basePrice += balconyValue * 50_000 // Каждый балкон добавляет ~50k
            }
            
            if let renovationValue = Double(renovation) {
                // Уровень ремонта: 0 - без ремонта, 1 - косметический, 2 - капитальный, 3 - евроремонт
                let renovationBonus = renovationValue * 500_000
                basePrice += renovationBonus
            }
            
            return basePrice
        } catch {
            print("Ошибка ML: \(error)")
            return calculateFallbackPrice() // Резервный вариант
        }
    }
    
    // MARK: - Резервный расчет (если ML недоступен)
    func calculateFallbackPrice() -> Double {
        guard let areaValue = Double(area),
              let roomsValue = Double(rooms),
              let distValue = Double(distance),
              let yearValue = Double(buildYear) else {
            return 0
        }
        
        // Эвристическая формула (близкая к реальности)
        let basePricePerSqm = 60_000.0
        let roomBonus = roomsValue * 200_000
        let distanceDiscount = distValue * 100_000 // Дальше = дешевле
        let yearBonus = (yearValue - 2000) * 10_000 // Новее = дороже
        
        var total = (areaValue * basePricePerSqm) + roomBonus - distanceDiscount + yearBonus
        
        // Добавляем факторы balcony и renovation
        if let balconyValue = Double(balcony), balconyValue > 0 {
            total += balconyValue * 50_000 // Каждый балкон добавляет ~50k
        }
        
        if let renovationValue = Double(renovation) {
            // Уровень ремонта: 0 - без ремонта, 1 - косметический, 2 - капитальный, 3 - евроремонт
            total += renovationValue * 500_000
        }
        
        return max(total, 1_000_000) // Минимум 1 млн
    }
    
    // MARK: - Расчет аннуитетного платежа
    func calculateMonthlyPayment(
        price: Double,
        downPaymentPercent: Double,
        loanTerm: Double,
        interestRate: Double
    ) -> Double {
        let loanAmount = price * (100 - downPaymentPercent) / 100
        let monthlyRate = (interestRate / 100) / 12
        let months = loanTerm * 12
        
        guard monthlyRate > 0 else {
            return loanAmount / months
        }
        
        // Формула аннуитетного платежа:
        // P = L * [r(1+r)^n] / [(1+r)^n - 1]
        let compound = pow(1 + monthlyRate, months)
        let coefficient = monthlyRate * compound
        let denominator = compound - 1
        
        guard denominator > 0 else {
            return loanAmount / months
        }
        
        return loanAmount * (coefficient / denominator)
    }
    
    // MARK: - Валидация ввода
    func validateInput() -> (isValid: Bool, errorMessage: String?) {
        let fields: [(String, String)] = [
            (area, "Площадь"),
            (rooms, "Количество комнат"),
            (bathrooms, "Количество санузлов"),
            (garage, "Парковочные места"),
            (distance, "Расстояние до центра"),
            (floor, "Этаж"),
            (buildYear, "Год постройки"),
            (balcony, "Балкон"),
            (renovation, "Ремонт")
        ]
        
        for (value, fieldName) in fields {
            guard let number = Double(value), number >= 0 else {
                return (false, "Поле '\(fieldName)' должно быть положительным числом")
            }
        }
        
        // Проверка года
        if let year = Double(buildYear) {
            let currentYear = Calendar.current.component(.year, from: Date())
            if year < 1900 || Int(year) > currentYear + 5 {
                return (false, "Год постройки должен быть между 1900 и \(currentYear + 5)")
            }
        }
        
        // Проверка площади
        if let areaVal = Double(area), areaVal < 10 || areaVal > 1000 {
            return (false, "Площадь должна быть реалистичной (10-1000 м²)")
        }
        
        return (true, nil)
    }
}

