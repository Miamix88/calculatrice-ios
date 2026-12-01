//
//  ContentView.swift
//  Calculatrice
//
//  Interface : afficheur + clavier, au style de la calculatrice iOS.
//

import SwiftUI

// MARK: - Palette

enum Theme {
    static let background = Color.black
    static let key = Color(white: 0.19)
    static let functionKey = Color(white: 0.68)
    static let operationKey = Color(red: 1.0, green: 0.62, blue: 0.04)
    static let label = Color.white
    static let secondaryLabel = Color.white.opacity(0.45)
}

// MARK: - Écran principal

struct ContentView: View {
    @State private var model = CalculatorModel()

    var body: some View {
        GeometryReader { proxy in
            let layout = LayoutMetrics(size: proxy.size)

            VStack(spacing: 0) {
                Spacer(minLength: layout.spacing)

                DisplayView(model: model, fontSize: layout.displayFont)

                KeypadView(model: model, metrics: layout)
                    .padding(.top, layout.spacing * 1.5)
            }
            .padding(.horizontal, layout.horizontalPadding)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sensoryFeedback(.impact(weight: .light), trigger: model.pressCount)
    }
}

// MARK: - Dimensions

struct LayoutMetrics {
    let spacing: CGFloat = 12
    let horizontalPadding: CGFloat = 18
    let button: CGFloat
    let displayFont: CGFloat
    let keyFont: CGFloat

    init(size: CGSize) {
        let maxKeypadWidth: CGFloat = 420
        let availableWidth = min(size.width - 2 * horizontalPadding, maxKeypadWidth)

        let widthLimit = (availableWidth - 3 * spacing) / 4
        let heightLimit = (size.height - 200) / 5 - spacing

        let button = max(44, min(widthLimit, heightLimit, 92))
        self.button = button
        self.displayFont = min(88, max(40, button * 0.98))
        self.keyFont = button * 0.44
    }
}

// MARK: - Afficheur

private struct DisplayView: View {
    let model: CalculatorModel
    let fontSize: CGFloat

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(model.expression.isEmpty ? " " : model.expression)
                .font(.system(size: max(15, fontSize * 0.28), weight: .regular, design: .rounded))
                .foregroundStyle(Theme.secondaryLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(model.display)
                .font(.system(size: fontSize, weight: .light, design: .rounded))
                .foregroundStyle(Theme.label)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.15), value: model.display)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.display)
        .accessibilityValue(model.expression)
    }
}

// MARK: - Clavier

private struct KeypadView: View {
    let model: CalculatorModel
    let metrics: LayoutMetrics

    private var spacing: CGFloat { metrics.spacing }
    private var size: CGFloat { metrics.button }

    var body: some View {
        VStack(spacing: spacing) {
            HStack(spacing: spacing) {
                key(model.clearLabel, kind: .function) { model.clear() }
                key("±", kind: .function) { model.toggleSign() }
                key("%", kind: .function) { model.percent() }
                operatorKey(.divide)
            }

            HStack(spacing: spacing) {
                digit("7")
                digit("8")
                digit("9")
                operatorKey(.multiply)
            }

            HStack(spacing: spacing) {
                digit("4")
                digit("5")
                digit("6")
                operatorKey(.subtract)
            }

            HStack(spacing: spacing) {
                digit("1")
                digit("2")
                digit("3")
                operatorKey(.add)
            }

            HStack(spacing: spacing) {
                wideKey("0") { model.inputDigit("0") }
                key(model.decimalKey) { model.inputDecimal() }
                key("=", kind: .operation) { model.equals() }
            }
        }
    }

    // MARK: Fabriques de touches

    private func digit(_ value: String) -> some View {
        key(value) { model.inputDigit(value) }
    }

    private func operatorKey(_ operation: CalculatorModel.Operation) -> some View {
        key(
            operation.symbol,
            kind: .operation,
            isActive: model.activeOperation == operation
        ) {
            model.setOperation(operation)
        }
    }

    private func wideKey(_ title: String, action: @escaping () -> Void) -> some View {
        CalcButton(
            title: title,
            width: size * 2 + spacing,
            height: size,
            fontSize: metrics.keyFont,
            action: action
        )
    }

    private func key(
        _ title: String,
        kind: CalcButton.Kind = .number,
        isActive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        CalcButton(
            title: title,
            kind: kind,
            isActive: isActive,
            width: size,
            height: size,
            fontSize: metrics.keyFont,
            action: action
        )
    }
}

// MARK: - Touche

struct CalcButton: View {
    enum Kind {
        case number, function, operation
    }

    let title: String
    var kind: Kind = .number
    var isActive = false
    let width: CGFloat
    let height: CGFloat
    let fontSize: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: fontSize, weight: .medium, design: .rounded))
                .foregroundStyle(foregroundColor)
                .frame(width: width, height: height)
                .background(backgroundColor, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(accessibilityText)
    }

    private var backgroundColor: Color {
        switch kind {
        case .number:    return Theme.key
        case .function:  return Theme.functionKey
        case .operation: return isActive ? .white : Theme.operationKey
        }
    }

    private var foregroundColor: Color {
        switch kind {
        case .number:    return .white
        case .function:  return .black
        case .operation: return isActive ? Theme.operationKey : .white
        }
    }

    private var accessibilityText: String {
        switch title {
        case "÷": return "Diviser"
        case "×": return "Multiplier"
        case "−": return "Soustraire"
        case "+": return "Additionner"
        case "=": return "Égal"
        case "±": return "Changer le signe"
        case "%": return "Pourcentage"
        case "AC", "C": return "Effacer"
        case ".", ",": return "Virgule"
        default: return title
        }
    }
}

// MARK: - Animation d'appui

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.14 : 0)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Aperçu

#Preview {
    ContentView()
}
