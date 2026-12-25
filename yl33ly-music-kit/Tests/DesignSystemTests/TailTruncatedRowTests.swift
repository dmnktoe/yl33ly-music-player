import Testing
@testable import DesignSystem

@Suite("Tail-truncated row")
struct TailTruncatedRowTests {
    @Test("Views that fit keep their ideal width")
    func keepsIdealWidths() {
        #expect(TailTruncatedRow.widths(ideals: [50, 30], available: 100, minimum: 15) == [50, 30])
        #expect(TailTruncatedRow.widths(ideals: [], available: 100, minimum: 15) == [])
    }

    @Test("The first view that doesn't fit takes the rest, later views get nothing")
    func cutsAtOnePlace() {
        #expect(TailTruncatedRow.widths(ideals: [40, 10, 60, 20], available: 70, minimum: 15) == [40, 10, 20, 0])
    }

    @Test("A rest too narrow to read moves the cut to the view before")
    func movesCutBack() {
        #expect(TailTruncatedRow.widths(ideals: [50, 60], available: 55, minimum: 15) == [49, 0])
        #expect(TailTruncatedRow.widths(ideals: [50, 8, 60], available: 62, minimum: 15) == [49, 0, 0])
    }

    @Test("A first view wider than the row is cut to the row")
    func cutsFirstView() {
        #expect(TailTruncatedRow.widths(ideals: [100], available: 60, minimum: 15) == [60])
        #expect(TailTruncatedRow.widths(ideals: [100, 20], available: 5, minimum: 15) == [5, 0])
    }
}
