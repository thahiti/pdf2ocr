import Testing

@testable import ScanFlowBackend

struct MedianTests {
    @Test("홀수 개 중앙값")
    func median_oddCount_returnsMiddle() {
        #expect(median([1, 3, 5]) == 3)
        #expect(median([10, 20, 30, 40, 50]) == 30)
    }

    @Test("짝수 개 평균")
    func median_evenCount_returnsAverage() {
        #expect(median([1, 3]) == 2)
        #expect(median([10, 20, 30, 40]) == 25)
    }

    @Test("빈 배열 → 0")
    func median_empty_returnsZero() {
        #expect(median([]) == 0)
    }

    @Test("단일 값")
    func median_singleValue_returnsSelf() {
        #expect(median([42]) == 42)
    }
}
