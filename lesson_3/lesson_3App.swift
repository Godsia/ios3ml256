//
// MortgageMLCalculatorApp.swift
// MortgageMLCalculator
//
// Created by Tengis Angrikov on 30.01.2026.
//

import SwiftUI

@main
struct MortgageMLCalculatorApp: App {
    init() {
        // Подавляем системные предупреждения о constraints в консоли
        UserDefaults.standard.set(false, forKey: "_UIConstraintBasedLayoutLogUnsatisfiable")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
