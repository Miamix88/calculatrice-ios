//
//  CalculatorModel.swift
//  Calculatrice
//
//  Moteur de la calculatrice : logique de calcul, saisie et formatage.
//

import Foundation
import Observation

@Observable
final class CalculatorModel {

    // MARK: - Opérations

    enum Operation: String, CaseIterable {
        case add = "+"
        case subtract = "−"
        case multiply = "×"
        case divide = "÷"

        var symbol: String { rawValue }
    }

    // MARK: - État observable

    /// Texte affiché en grand.
    private(set) var display: String = "0"
    /// Ligne discrète au-dessus (ex. « 12 × »).
    private(set) var expression: String = ""
    /// Opération en attente, mise en évidence sur le clavier.
    private(set) var activeOperation: Operation?
    /// Vrai après une erreur (division par zéro, dépassement…).
    private(set) var isError = false
    /// Compteur incrémenté à chaque appui : sert au retour haptique.
    private(set) var pressCount = 0

    // MARK: - État interne

    /// Saisie brute en cours ("12", "12.", "-0.5"). `nil` = pas de saisie.
    private var typed: String?
    /// Valeur courante lorsqu'aucune saisie n'est en cours.
    private var value: Double = 0
    /// Premier opérande de l'opération en attente.
    private var accumulator: Double?
    /// Opération en attente.
    private var pending: Operation?

    /// Nombre maximal de chiffres saisis.
    private let maxDigits = 9

    // MARK: - Libellés

    /// « C » quand il y a quelque chose à effacer, « AC » sinon.
    var clearLabel: String {
        if isError { return "AC" }
        if let typed, typed != "0", typed != "-0" { return "C" }
        return "AC"
    }

    /// Séparateur décimal de la locale (virgule en français).
    var decimalKey: String {
        Locale.current.decimalSeparator ?? "."
    }

    // MARK: - Appuis clavier

    func inputDigit(_ digit: String) {
        resetIfNeeded()
        expression = ""

        if typed == nil {
            typed = digit
        } else if typed == "0" {
            typed = digit
        } else if typed == "-0" {
            typed = "-" + digit
        } else if digitCount(in: typed!) < maxDigits {
            typed! += digit
        }

        refresh()
    }

    func inputDecimal() {
        resetIfNeeded()
        expression = ""

        if typed == nil {
            typed = "0."
        } else if !typed!.contains(".") {
            typed! += "."
        }

        refresh()
    }

    func toggleSign() {
        resetIfNeeded()

        if let typed {
            if typed.hasPrefix("-") {
                self.typed = String(typed.dropFirst())
            } else {
                self.typed = "-" + typed
            }
        } else {
            value = value == 0 ? 0 : -value
        }

        refresh()
    }

    func percent() {
        resetIfNeeded()

        let result = currentValue / 100
        if typed != nil, let text = plainString(result) {
            typed = text
        } else {
            typed = nil
            value = result
        }

        refresh()
    }

    func setOperation(_ operation: Operation) {
        resetIfNeeded()

        let operand = currentValue

        // On enchaîne le calcul si une opération est déjà en attente
        // et que l'utilisateur vient de saisir un second nombre.
        if let pending, let accumulator, typed != nil {
            let result = compute(accumulator, operand, pending)
            guard result.isFinite else {
                fail()
                return
            }
            self.accumulator = result
            value = result
            typed = nil
        } else if accumulator == nil || typed != nil {
            accumulator = operand
            value = operand
            typed = nil
        }
        // Sinon (simple changement d'opérateur) on garde l'accumulateur.

        pending = operation
        activeOperation = operation
        expression = "\(format(accumulator ?? operand)) \(operation.symbol)"

        refresh()
    }

    func equals() {
        resetIfNeeded()

        guard let pending, let accumulator else {
            if let typed {
                value = Double(typed) ?? value
                self.typed = nil
            }
            expression = ""
            activeOperation = nil
            refresh()
            return
        }

        let operand = currentValue
        let result = compute(accumulator, operand, pending)

        guard result.isFinite else {
            fail()
            return
        }

        expression = "\(format(accumulator)) \(pending.symbol) \(format(operand)) ="
        value = result
        self.accumulator = nil
        self.pending = nil
        activeOperation = nil
        typed = nil

        refresh()
    }

    func clear() {
        if let typed, typed != "0", typed != "-0" {
            self.typed = "0"
            refresh()
            return
        }
        resetAll()
        refresh()
    }

    // MARK: - Calcul

    private func compute(_ lhs: Double, _ rhs: Double, _ operation: Operation) -> Double {
        switch operation {
        case .add:      return lhs + rhs
        case .subtract: return lhs - rhs
        case .multiply: return lhs * rhs
        case .divide:   return rhs == 0 ? .nan : lhs / rhs
        }
    }

    private var currentValue: Double {
        if let typed {
            // « 12. » est accepté par Double(_:).
            return Double(typed) ?? 0
        }
        return value
    }

    // MARK: - États

    private func resetIfNeeded() {
        if isError { resetAll() }
    }

    private func resetAll() {
        typed = nil
        value = 0
        accumulator = nil
        pending = nil
        activeOperation = nil
        expression = ""
        isError = false
        display = "0"
    }

    private func fail() {
        typed = nil
        value = 0
        accumulator = nil
        pending = nil
        activeOperation = nil
        expression = ""
        isError = true
        display = "Erreur"
        refresh()
    }

    private func refresh() {
        if isError { return }
        display = typed.map(displayString(for:)) ?? format(value)
        pressCount &+= 1
    }

    // MARK: - Formatage

    private static let decimalFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.maximumFractionDigits = 9
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    private static let scientificFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.numberStyle = .scientific
        formatter.maximumFractionDigits = 4
        formatter.exponentSymbol = "e"
        return formatter
    }()

    private func format(_ value: Double) -> String {
        guard value.isFinite else { return "Erreur" }

        let magnitude = abs(value)
        if magnitude != 0, magnitude >= 1e12 || magnitude < 1e-9 {
            return Self.scientificFormatter.string(from: NSNumber(value: value)) ?? "0"
        }
        return Self.decimalFormatter.string(from: NSNumber(value: value)) ?? "0"
    }

    /// Affiche une saisie brute en ajoutant les séparateurs de milliers
    /// sans perdre le point décimal ni les zéros en fin de saisie.
    private func displayString(for typed: String) -> String {
        let separator = Locale.current.decimalSeparator ?? "."
        let parts = typed.split(separator: ".", omittingEmptySubsequences: false)
        let integerPart = String(parts.first ?? "0")
        let isNegative = integerPart.hasPrefix("-")
        let digits = isNegative ? String(integerPart.dropFirst()) : integerPart

        var result = (isNegative ? "-" : "") + groupedDigits(digits)
        if parts.count > 1 {
            result += separator + String(parts[1])
        }
        return result
    }

    private func groupedDigits(_ digits: String) -> String {
        guard !digits.isEmpty else { return "0" }

        let separator = Locale.current.groupingSeparator ?? " "
        var reversed = ""
        for (index, character) in digits.reversed().enumerated() {
            if index > 0, index % 3 == 0 { reversed.append(separator) }
            reversed.append(character)
        }
        return String(reversed.reversed())
    }

    private func digitCount(in typed: String) -> Int {
        typed.reduce(into: 0) { count, character in
            if character.isNumber { count += 1 }
        }
    }

    /// Représentation décimale simple, utilisable dans la zone de saisie.
    private func plainString(_ value: Double) -> String? {
        guard value.isFinite else { return nil }
        let text = String(value)
        guard !text.lowercased().contains("e") else { return nil }
        return text
    }
}
