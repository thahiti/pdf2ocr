# ScanFlow — Project Instructions

## Project Overview

ScanFlow는 스캔된 PDF를 Markdown으로 변환하는 macOS 데스크탑 앱이다.
- **Backend**: Swift CLI Executable (SPM) — PDF → Layout → Classification → OCR → Markdown
- **Frontend**: SwiftUI macOS App — PDF 뷰어, 레이아웃 오버레이, Markdown 프리뷰
- **IPC**: 파일 시스템 기반 통신 (작업 디렉토리 `/output/{job_id}/`)
- **PRD**: `PRD.md` 참조

## Development Methodology: TDD (Test-Driven Development)

**반드시 Red-Green-Refactor 사이클을 따를 것.**

1. **Red**: 실패하는 테스트를 먼저 작성
2. **Green**: 테스트를 통과하는 최소한의 코드 작성
3. **Refactor**: 모든 테스트가 통과하는 상태에서 구조 개선

### TDD Rules
- 프로덕션 코드를 작성하기 전에 반드시 실패하는 테스트가 존재해야 함
- 테스트가 통과하면 즉시 리팩토링 기회를 확인
- 테스트는 행동(behavior)을 검증하지, 구현(implementation)을 검증하지 않음
- 각 테스트는 독립적이어야 하며, 테스트 간 공유 상태 금지
- 테스트 당 하나의 논리적 assertion 그룹

### Test Naming Convention
```
test_[unitOfWork]_[scenario]_[expectedResult]
```
예시:
```swift
func test_classifyBlock_fontHeightAboveThreshold_returnsHeading()
func test_recognizeText_lowConfidence_fallsBackToImage()
```

### Test Framework
- Swift Testing (`import Testing`) 사용 (XCTest 대신)
- `@Test` 어트리뷰트와 `#expect` 매크로 사용
- 테스트 그룹은 `struct` 사용 (class 아님)
- `init`/`deinit`으로 setup/teardown

```swift
import Testing

struct BlockClassifierTests {
    let sut: BlockClassifier

    init() {
        sut = BlockClassifier(rules: DefaultRules.all)
    }

    @Test("Blocks in header zone are classified as header")
    func classifyBlock_headerZone_returnsHeader() {
        let block = LayoutBlock.fixture(positionZone: .header)
        let result = sut.classify(block, context: .default)
        #expect(result.type == .header)
        #expect(result.action == .skip)
    }
}
```

## Swift 6 & Concurrency

### Strict Concurrency
- Swift 6 strict concurrency mode 활성화
- `@unchecked Sendable`, `nonisolated(unsafe)` 사용 금지 (정당한 사유 + 코멘트 없이)
- 공유 가변 상태는 `actor` 사용
- UI-bound 타입은 명시적으로 `@MainActor` 마킹

### Concurrency Patterns
```swift
// GOOD: Actor for shared state
actor StatusWriter {
    func update(_ status: JobStatus) async throws { ... }
}

// GOOD: Explicit MainActor
@MainActor
final class AppState: ObservableObject { ... }

// BAD: Manual locking
class UnsafeState {
    let lock = NSLock()
    var data: [String] = []  // Don't do this
}
```

### Async/Await
- Vision framework 호출은 async/await로 래핑
- `withCheckedThrowingContinuation`으로 콜백 기반 API 브릿징
- `DispatchQueue.main.async` 대신 `@MainActor` 사용

## Architecture & Design Principles

### SOLID Principles
- **SRP**: 각 타입은 하나의 책임만. 파일명 = 타입명
- **OCP**: 분류 규칙은 `ClassificationRule` 프로토콜로 확장 (규칙 체인 패턴)
- **LSP**: 프로토콜 준수 타입은 대체 가능해야 함
- **ISP**: 프로토콜은 작고 집중적으로
- **DIP**: 상위 모듈은 프로토콜에 의존, 구현체에 직접 의존하지 않음

### Functional Programming Style
- 순수 함수 선호: 동일 입력 → 동일 출력, 부수효과 없음
- `map`/`flatMap`/`compactMap`/`filter`/`reduce` 사용 (명령형 루프 대신)
- 값 타입(`struct`, `enum`) 우선, 참조 타입(`class`)은 필요할 때만
- 불변성 선호: `let` 우선, `var`는 필요할 때만

```swift
// GOOD: Functional transformation
let ocrTargets = classifiedBlocks
    .filter { $0.action == .ocr }
    .sorted(by: { $0.readingOrder < $1.readingOrder })

// BAD: Imperative loop
var ocrTargets: [ClassifiedBlock] = []
for block in classifiedBlocks {
    if block.action == .ocr {
        ocrTargets.append(block)
    }
}
```

### Dependency Injection
- 생성자 주입(constructor injection) 사용
- 프로토콜 기반으로 테스트 시 mock/stub 주입 가능하게
- Frontend와 Backend는 파일 시스템으로만 통신 (직접 import 금지)

```swift
// GOOD
struct OCRProcessor {
    private let engine: OCREngine  // protocol
    private let postProcessor: TextPostProcessing  // protocol

    init(engine: OCREngine, postProcessor: TextPostProcessing) {
        self.engine = engine
        self.postProcessor = postProcessor
    }
}
```

## Coding Standards

### Naming Conventions
| Element | Convention | Example |
|---------|-----------|---------|
| Types, Protocols | `UpperCamelCase` | `LayoutBlock`, `OCREngine` |
| Functions, variables | `lowerCamelCase` | `recognizeText`, `pageCount` |
| Boolean properties | `is`/`has`/`can`/`should` prefix | `isEmpty`, `hasResults` |
| Acronyms | 소문자 통일 (2~3글자도) | `ocrResult`, `pdfPath`, `urlString` |
| Enum cases | `lowerCamelCase` | `.heading`, `.paragraph`, `.listItem` |
| Factory methods | `make` prefix | `makeRequest()`, `makeDetector()` |
| File names | 주요 타입명과 동일 | `LayoutBlock.swift`, `OCRProcessor.swift` |

### Formatting
- 들여쓰기: 4 spaces (탭 금지)
- 줄 길이: 최대 120자
- trailing whitespace 금지
- 여는 중괄호는 같은 줄에
- 파라미터가 많으면 줄 바꿈

```swift
// Multi-line parameters
func processPage(
    image: CGImage,
    pageNumber: Int,
    settings: JobSettings,
    outputDirectory: URL
) async throws -> PageResult {
    // ...
}
```

### Access Control
- 기본은 `internal` (명시 불필요)
- 모듈 외부에 노출할 것만 `public`
- 구현 상세는 `private` 또는 `fileprivate`
- 테스트에서만 접근 필요하면 `@testable import` 활용

### Type Safety
- 엄밀한 타입힌트 사용 (옵셔널, 제네릭 포함)
- `Any`, `AnyObject` 사용 최소화
- Typed throws 사용 (Swift 6)

```swift
// GOOD: Typed throws
enum LayoutError: Error, Sendable {
    case invalidImage
    case detectionFailed(underlying: Error)
    case noBlocksDetected
}

func detectLayout(in image: CGImage) async throws(LayoutError) -> LayoutResult {
    // ...
}
```

### Documentation
- Google 스타일 docstring
- `public` API에는 반드시 문서화
- `internal` 코드는 코드가 자체 설명적이면 생략 가능
- 복잡한 알고리즘에는 주석으로 의도 설명

```swift
/// PDF 페이지를 CGImage로 렌더링한다.
///
/// - Parameters:
///   - page: 렌더링할 PDF 페이지
///   - dpi: 렌더링 해상도 (기본 300)
/// - Returns: 렌더링된 CGImage
/// - Throws: `RenderError.invalidPage` 페이지가 유효하지 않을 때
func render(page: PDFPage, dpi: Int = 300) throws(RenderError) -> CGImage {
    // ...
}
```

## Error Handling

### Error Types
- 도메인별 에러 `enum` 정의 (`LayoutError`, `OCRError`, `ClassificationError`)
- `Error` + `Sendable` 준수
- 개발자용 로그 메시지와 사용자용 메시지 분리

```swift
enum OCRError: Error, Sendable {
    case invalidImage
    case recognitionFailed(underlying: Error)
    case unsupportedLanguage(String)
    case lowConfidence(actual: Float, threshold: Float)
}
```

### Error Handling Rules
- `try!` 프로덕션 코드에서 금지
- `try?`는 에러를 의도적으로 무시할 때만 (코멘트 필수)
- 에러는 적절한 수준에서 처리 (가능한 상위에서)
- `fatalError`/`precondition`은 프로그래머 에러(불변조건 위반)에만

## Logging

### swift-log 사용
```swift
import Logging

// 모듈/기능별 Logger 인스턴스
let logger = Logger(label: "com.scanflow.backend.ocr")

// 구조화된 메타데이터 사용
logger.info("Page processing completed", metadata: [
    "page": "\(pageNumber)",
    "blocks": "\(blockCount)",
    "duration_ms": "\(duration)"
])
```

### Log Levels
| Level | 용도 |
|-------|------|
| `debug` | 개발 진단용 (프로덕션 비활성) |
| `info` | 정상 운영 이벤트 (페이지 처리 완료 등) |
| `warning` | 비정상이지만 복구 가능 (낮은 confidence 등) |
| `error` | 실패, 조치 필요 (Vision 요청 실패 등) |
| `critical` | 시스템 수준 장애 |

### Logging Rules
- `print()` 프로덕션 코드에서 금지, `Logger` 사용
- 민감한 데이터(파일 경로 등) 로깅 시 주의
- 고빈도 루프 내에서는 `debug` 또는 `trace` 레벨만
- 구조화된 메타데이터(key-value) 사용, 문자열 보간 최소화

## Vision Framework Usage

### OCR Configuration
- 문서 스캔: `.accurate` 레벨
- 레이아웃 감지용 빠른 텍스트 인식: `.fast` 레벨
- `recognitionLanguages` 명시적 지정 (`["ko", "en"]`)
- `usesLanguageCorrection = true` (자연어 텍스트)
- confidence threshold 기반 이미지 폴백

### Best Practices
- 전체 페이지 대신 블록 영역별 크롭 후 OCR (성능 + 정확도)
- confidence score 반드시 확인, 임계값 미만이면 이미지 폴백
- Vision 요청은 비동기로, 메인 스레드 차단 금지

## Package Structure

```
ScanFlowBackend/
├── Package.swift
├── Sources/ScanFlowBackend/
│   ├── main.swift
│   ├── Core/          # Job, Status, Pipeline, FileOutputManager
│   ├── Models/        # BoundingBox, LayoutBlock, ClassifiedBlock, BlockType
│   ├── Stage1_Layout/ # LayoutDetector, VisionTextDetector, BlockClusterer, ...
│   ├── Stage2_Classification/ # BlockClassifier, Rules/, ImageCropper, ...
│   ├── Stage3_OCR/    # OCRProcessor, VisionOCREngine, TextPostProcessor, MarkdownAssembler
│   └── Utilities/     # PDFRenderer, ImageUtils, Logger
├── Tests/ScanFlowBackendTests/
│   ├── Fixtures/      # 테스트용 PDF/이미지
│   └── *Tests.swift
└── Resources/
```

### Dependencies (최소화)
- `swift-argument-parser` (CLI 파싱)
- `swift-log` (로깅)
- 시스템 프레임워크: Vision, PDFKit, CoreImage (import만)

## Git Conventions

### Commit Messages
- 한국어 또는 영어 (일관성 유지)
- `feat:`, `fix:`, `test:`, `refactor:`, `docs:` prefix 사용
- 예: `feat: add BlockClusterer with adjacent bbox merging`
- 예: `test: add LayoutDetector tests for single-column pages`

### Branch Naming
- `feat/stage1-layout-detection`
- `fix/ocr-confidence-threshold`
- `test/block-classifier-rules`

## Build & Test Commands

```bash
# Build
swift build

# Test
swift test

# Test with verbose output
swift test --verbose

# Run backend CLI
swift run scanflow-backend <pdf-path> <output-dir> --verbose
```
