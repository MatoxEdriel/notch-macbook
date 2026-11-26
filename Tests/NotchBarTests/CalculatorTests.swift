import Testing
@testable import NotchBar

struct CalculatorTests {
    @Test func basicOperations() {
        #expect(Calculator.evaluate("12*3 + 4") == 40)
        #expect(Calculator.evaluate("150 / 4") == 37.5)
        #expect(Calculator.evaluate("10 - 2 - 3") == 5)
    }

    @Test func precedenceAndParentheses() {
        #expect(Calculator.evaluate("2 + 3 * 4") == 14)
        #expect(Calculator.evaluate("(2 + 3) * 4") == 20)
        #expect(Calculator.evaluate("2^10") == 1024)
        #expect(Calculator.evaluate("2^3^2") == 512)
    }

    @Test func unaryAndPercent() {
        #expect(Calculator.evaluate("-5 + 2") == -3)
        #expect(Calculator.evaluate("50%") == 0.5)
        #expect(Calculator.evaluate("200 * 10%") == 20)
        #expect(Calculator.evaluate("120 - 15%") == 102)
        #expect(Calculator.evaluate("100 + 10%") == 110)
        #expect(Calculator.evaluate("100 + 10% * 2") == 100.2)
    }

    @Test func commaAsDecimalAndUnicodeOperators() {
        #expect(Calculator.evaluate("37,5 * 2") == 75)
        #expect(Calculator.evaluate("6 × 7") == 42)
        #expect(Calculator.evaluate("9 ÷ 3") == 3)
        #expect(Calculator.evaluate("8 − 3") == 5)
    }

    @Test func invalidInputReturnsNil() {
        #expect(Calculator.evaluate("") == nil)
        #expect(Calculator.evaluate("2 +") == nil)
        #expect(Calculator.evaluate("(2 + 3") == nil)
        #expect(Calculator.evaluate("abc") == nil)
        #expect(Calculator.evaluate("1 / 0") == nil)
        #expect(Calculator.evaluate("1.2.3") == nil)
    }

    @Test func formatting() {
        #expect(Calculator.format(37.5) == "37,5")
        #expect(Calculator.format(1024) == "1.024")
        #expect(Calculator.format(0.1 + 0.2) == "0,3")
    }
}
