import Testing

@testable import ScanFlowBackend

struct StatusTests {
    @Test("초기 상태는 queued")
    func statusUpdate_initialState_isQueued() {
        let status = JobStatus.initial(totalPages: 10)
        #expect(status.state == .queued)
        #expect(status.currentPage == 0)
        #expect(status.pagesCompleted.isEmpty)
    }

    @Test("페이지 시작 시 processing")
    func statusUpdate_afterPageStart_isProcessing() {
        var status = JobStatus.initial(totalPages: 10)
        status.startPage(1, step: .layout)
        #expect(status.state == .processing)
        #expect(status.currentPage == 1)
        #expect(status.currentStep == .layout)
    }

    @Test("페이지 완료 시 목록에 추가")
    func statusUpdate_pageComplete_addsToCompleted() {
        var status = JobStatus.initial(totalPages: 10)
        status.startPage(1, step: .layout)
        status.completePage(1)
        #expect(status.pagesCompleted == [1])
    }

    @Test("전체 완료 시 completed")
    func statusUpdate_allPagesComplete_isCompleted() {
        var status = JobStatus.initial(totalPages: 2)
        status.completePage(1)
        status.completePage(2)
        status.complete()
        #expect(status.state == .completed)
    }

    @Test("에러 발생 시 failed")
    func statusUpdate_error_isFailed() {
        var status = JobStatus.initial(totalPages: 10)
        status.fail("test error")
        #expect(status.state == .failed)
        #expect(status.error == "test error")
    }

    @Test("페이지 실패 기록")
    func statusUpdate_pageFail_recordsInPagesFailed() {
        var status = JobStatus.initial(totalPages: 10)
        status.failPage(3, error: "OCR failed")
        #expect(status.pagesFailed == [3])
        #expect(status.error == "OCR failed")
    }
}
