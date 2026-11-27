import Testing
@testable import NotchBar

struct CalcInputTests {
    @Test func typingOperatorTurnsNumberIntoToken() {
        var input = CalcInput()
        input.update("120")
        #expect(input.tokens.isEmpty)
        #expect(input.current == "120")
        input.update("120+")
        #expect(input.tokens == [.number("120"), .op(.add)])
        #expect(input.current == "")
    }

    @Test func chainsManyNumbers() {
        var input = CalcInput()
        input.update("120+45,50*2")
        #expect(input.tokens == [.number("120"), .op(.add), .number("45,50"), .op(.mul)])
        #expect(input.current == "2")
        #expect(input.expression == "120+45,50*2")
        #expect(input.result == 211)
    }

    @Test func typingAndDeletingNeverDuplicates() {
        var input = CalcInput()
        for text in ["1", "12", "120", "120+", "120+4", "120+", "120", "12"] { input.update(text) }
        #expect(input.tokens.isEmpty)
        #expect(input.current == "12")
        input.update("120+4")
        #expect(input.tokens == [.number("120"), .op(.add)])
        #expect(input.current == "4")
    }

    @Test func keyboardAliasesForOperators() {
        var input = CalcInput()
        input.update("10x3/2-")
        #expect(input.tokens.map(\.text) == ["10", "×", "3", "÷", "2", "−"])
    }

    @Test func operatorRightAfterOperatorReplacesIt() {
        var input = CalcInput()
        input.update("120+*")
        #expect(input.tokens == [.number("120"), .op(.mul)])
    }

    @Test func leadingMinusMakesNegativeNumber() {
        var input = CalcInput()
        input.update("-5")
        #expect(input.tokens.isEmpty)
        #expect(input.current == "-5")
        #expect(input.result == -5)
    }

    @Test func trailingOperatorShowsRunningTotal() {
        var input = CalcInput()
        input.update("120+80+")
        #expect(input.expression == "120+80")
        #expect(input.result == 200)
    }

    @Test func discountWithPercent() {
        var input = CalcInput()
        input.update("120-15%")
        #expect(input.result == 102)
    }

    @Test func ignoresLettersAndEmptyHasNoResult() {
        var input = CalcInput()
        input.update("1a2b")
        #expect(input.current == "12")
        input.clear()
        #expect(input.isEmpty)
        #expect(input.raw == "")
        #expect(input.result == nil)
    }
}
