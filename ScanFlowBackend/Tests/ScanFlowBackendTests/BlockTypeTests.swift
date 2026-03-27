import Foundation
import Testing

@testable import ScanFlowBackend

struct BlockTypeTests {
    @Test("모든 BlockType case의 JSON 왕복")
    func blockType_codable_allCasesRoundTrip() throws {
        for type in BlockType.allCases {
            let data = try JSONEncoder().encode(type)
            let decoded = try JSONDecoder().decode(BlockType.self, from: data)
            #expect(decoded == type)
        }
    }

    @Test("BlockType rawValue가 snake_case JSON key와 매핑")
    func blockType_rawValue_matchesJsonKey() {
        #expect(BlockType.listItem.rawValue == "list_item")
        #expect(BlockType.pageNumber.rawValue == "page_number")
        #expect(BlockType.heading.rawValue == "heading")
        #expect(BlockType.paragraph.rawValue == "paragraph")
    }
}
