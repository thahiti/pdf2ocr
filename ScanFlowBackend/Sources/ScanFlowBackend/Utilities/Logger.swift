import Foundation
import Logging

/// 앱 전역 로거 팩토리
enum AppLogger {
    static func make(label: String, verbose: Bool = false) -> Logger {
        var logger = Logger(label: "com.scanflow.backend.\(label)")
        logger.logLevel = verbose ? .debug : .info
        return logger
    }
}

/// stdout JSON Lines 이벤트 출력
struct EventEmitter: Sendable {
    func emit(event: String, page: Int? = nil, stage: String? = nil) {
        var dict: [String: String] = [
            "event": event,
            "timestamp": ISO8601DateFormatter().string(from: Date()),
        ]
        if let page { dict["page"] = String(page) }
        if let stage { dict["stage"] = stage }

        if let data = try? JSONSerialization.data(
            withJSONObject: dict, options: []
        ),
            let line = String(data: data, encoding: .utf8)
        {
            print(line)
        }
    }
}
