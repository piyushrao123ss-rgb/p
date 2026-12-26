import SwiftUI

@main
struct NOVACalculatorApp: App {
    var body: some Scene {
        WindowGroup { CalculatorView() }
    }
}

struct CalculatorView: View {
    @State private var expression = ""
    @State private var display = "0"
    @State private var history: [String] = []
    @State private var scientific = false
    @State private var memory = 0.0
    @State private var error = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)
    private let basic = [["AC", "±", "%", "÷"], ["7", "8", "9", "×"], ["4", "5", "6", "−"], ["1", "2", "3", "+"], ["⌫", "0", ".", "="]]
    private let scientificKeys = ["sin", "cos", "tan", "√", "x²", "xʸ", "log", "ln", "π", "e", "(", ")", "!", "Ans"]

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.045, blue: 0.075).ignoresSafeArea()
            VStack(spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("NOVA").font(.system(size: 15, weight: .black, design: .rounded)).tracking(4).foregroundStyle(.cyan)
                        Text("CALCULATOR").font(.system(size: 10, weight: .semibold)).tracking(2).foregroundStyle(.white.opacity(0.45))
                    }
                    Spacer()
                    Button { scientific.toggle() } label: {
                        Image(systemName: scientific ? "function" : "function").font(.title3)
                            .foregroundStyle(.cyan).padding(12).background(.white.opacity(0.08), in: Circle())
                    }
                    Button { if let n = Double(display) { memory = n } } label: {
                        Text("M+").font(.headline).foregroundStyle(.cyan).padding(12).background(.white.opacity(0.08), in: Circle())
                    }
                }.padding(.top, 12)

                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 10) {
                    Text(expression.isEmpty ? "Ready for your next calculation" : expression)
                        .font(.system(size: 17, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.45))
                        .lineLimit(2).frame(maxWidth: .infinity, alignment: .trailing)
                    Text(display).font(.system(size: 54, weight: .light, design: .rounded))
                        .foregroundStyle(error ? .red : .white).lineLimit(1).minimumScaleFactor(0.35)
                        .contentTransition(.numericText()).frame(maxWidth: .infinity, alignment: .trailing)
                }.padding(.vertical, 20)

                if scientific {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(scientificKeys, id: \.self) { key in
                            Button { scientificTap(key) } label: {
                                Text(key).font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .frame(maxWidth: .infinity, minHeight: 43)
                                    .background(Color.cyan.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                                    .foregroundStyle(.cyan)
                            }
                        }
                    }
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(basic.flatMap { $0 }, id: \.self) { key in
                        Button { tap(key) } label: {
                            Text(key).font(.system(size: 23, weight: .medium, design: .rounded))
                                .frame(maxWidth: .infinity, minHeight: 64)
                                .background(key == "=" ? Color.cyan : (["÷","×","−","+","AC","±","%","⌫"].contains(key) ? Color.white.opacity(0.13) : Color.white.opacity(0.07)),
                                            in: RoundedRectangle(cornerRadius: 20))
                                .foregroundStyle(key == "=" ? Color.black : (["÷","×","−","+","AC","±","%","⌫"].contains(key) ? Color.cyan : .white))
                        }
                    }
                }

                HStack {
                    Button("History") { if let last = history.last { display = last; expression = "Previous answer" } }
                    Spacer()
                    Text("M  (memory.formatted())").foregroundStyle(.white.opacity(0.4))
                    Spacer()
                    Button("Clear history") { history.removeAll() }
                }.font(.system(size: 13, weight: .medium)).foregroundStyle(.cyan).padding(.top, 4)
            }.padding(.horizontal, 20).padding(.bottom, 12)
        }.preferredColorScheme(.dark)
    }

    private func tap(_ key: String) {
        error = false
        switch key {
        case "AC": expression = ""; display = "0"
        case "⌫":
            if !expression.isEmpty { expression.removeLast(); display = expression.isEmpty ? "0" : expression }
        case "±":
            if let n = Double(display) { display = format(-n); expression = display }
        case "%":
            if let n = Double(display) { display = format(n / 100); expression = display }
        case "=":
            do {
                let result = try ExpressionEvaluator.evaluate(expression)
                let answer = format(result)
                history.append("\(expression) = \(answer)")
                expression = answer; display = answer
            } catch { self.error = true; display = "Error" }
        case "+", "−", "×", "÷":
            let op = key == "−" ? "-" : (key == "×" ? "*" : (key == "÷" ? "/" : "+"))
            if !expression.isEmpty { expression += op; display = op }
        case ".":
            let tail = expression.split(whereSeparator: { "+-*/".contains($0) }).last ?? ""
            if !tail.contains(".") { expression += expression.isEmpty ? "0." : "."; display = expression }
        default:
            if display == "0" || ["+","-","*","/"].contains(display) { }
            expression += key; display = expression
        }
    }

    private func scientificTap(_ key: String) {
        error = false
        if key == "π" { expression += String(Double.pi); display = expression; return }
        if key == "e" { expression += String(M_E); display = expression; return }
        if key == "(" || key == ")" { expression += key; display = expression; return }
        if key == "Ans" { expression += history.last?.components(separatedBy: " = ").last ?? "0"; display = expression; return }
        guard let n = Double(display) else { return }
        let value: Double
        switch key {
        case "sin": value = sin(n * .pi / 180)
        case "cos": value = cos(n * .pi / 180)
        case "tan": value = tan(n * .pi / 180)
        case "√": value = sqrt(n)
        case "x²": value = n * n
        case "xʸ": expression += "^"; display = expression; return
        case "log": value = log10(n)
        case "ln": value = log(n)
        case "!": value = (1...max(1, min(170, Int(n))).reduce(1.0) { $0 * Double($1) })
        default: return
        }
        guard value.isFinite else { display = "Error"; error = true; return }
        display = format(value); expression = display
    }

    private func format(_ value: Double) -> String {
        if !value.isFinite { return "Error" }
        return value.rounded() == value ? String(format: "%.0f", value) : String(value)
    }
}

enum ExpressionEvaluator {
    private struct Parser {
        var chars: [Character]
        var index = 0
        mutating func skip() { while index < chars.count && chars[index].isWhitespace { index += 1 } }
        mutating func eat(_ c: Character) -> Bool { skip(); if index < chars.count && chars[index] == c { index += 1; return true }; return false }
        mutating func number() throws -> Double {
            skip()
            if eat("(") { let v = try sum(); guard eat(")") else { throw CalcError.invalid }; return v }
            let start = index
            if index < chars.count && (chars[index] == "+" || chars[index] == "-") { index += 1 }
            while index < chars.count && (chars[index].isNumber || chars[index] == ".") { index += 1 }
            guard start < index, let v = Double(String(chars[start..<index])) else { throw CalcError.invalid }
            return v
        }
        mutating func power() throws -> Double {
            var v = try number()
            if eat("^") { v = pow(v, try power()) }
            return v
        }
        mutating func product() throws -> Double {
            var v = try power()
            while true {
                if eat("*") { v *= try power() }
                else if eat("/") { let d = try power(); guard d != 0 else { throw CalcError.invalid }; v /= d }
                else { return v }
            }
        }
        mutating func sum() throws -> Double {
            var v = try product()
            while true {
                if eat("+") { v += try product() }
                else if eat("-") { v -= try product() }
                else { return v }
            }
        }
    }
    enum CalcError: Error { case invalid }
    static func evaluate(_ text: String) throws -> Double {
        var parser = Parser(chars: Array(text))
        let result = try parser.sum()
        parser.skip()
        guard parser.index == parser.chars.count, result.isFinite else { throw CalcError.invalid }
        return result
    }
}
