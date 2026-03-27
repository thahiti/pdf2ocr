# ScanFlow — PDF → Markdown 변환기 PRD

> **Version**: 1.0.0
> **Last Updated**: 2026-03-27
> **Target Platform**: macOS (primary), iOS (future port)
> **Language**: Swift 6 / SwiftUI

---

## 1. 제품 개요

### 1.1 목적

스캔된 PDF 파일을 입력받아, 페이지 단위로 Markdown 문서를 생성하는 macOS 데스크탑 애플리케이션. OCR이 불가능한 영역(수식, 그림, 구분선 등)은 이미지로 크롭하여 Markdown에 임베드한다.

### 1.2 핵심 설계 원칙

| 원칙 | 설명 |
|------|------|
| **Frontend-Backend 분리** | 두 레이어는 **파일 시스템을 통해서만 통신**. 직접적인 API 호출 없음 |
| **파일 기반 IPC** | 모든 중간 산출물(레이아웃 정보, OCR 결과, 이미지)은 파일로 저장 |
| **iOS 포팅 고려** | UIKit 의존 최소화, Foundation + Vision + PDFKit 중심 설계 |
| **점진적 출력** | 페이지 단위로 결과가 생성되며 Frontend는 실시간으로 반영 |
| **단일 책임** | Backend는 변환만, Frontend는 표시만 담당 |

### 1.3 아키텍처 개요

```
┌──────────────────────────────────────────────────────────┐
│                      macOS App                            │
│                                                          │
│  ┌─────────────────┐         ┌─────────────────────────┐ │
│  │   Frontend       │         │   Backend (CLI Process)  │ │
│  │   (SwiftUI)      │         │   (Swift Executable)     │ │
│  │                  │         │                          │ │
│  │  ┌────┐ ┌─────┐ │  파일   │  PDF → Layout → OCR     │ │
│  │  │PDF │ │ MD  │ │ ◀────▶ │       → Markdown         │ │
│  │  │View│ │View │ │  시스템  │                          │ │
│  │  └────┘ └─────┘ │         │                          │ │
│  └─────────────────┘         └─────────────────────────┘ │
│           │                            │                  │
│           └──────────┬─────────────────┘                  │
│                      ▼                                    │
│              작업 디렉토리 (Working Directory)              │
│              /output/{job_id}/                            │
└──────────────────────────────────────────────────────────┘
```

---

## 2. 작업 디렉토리 구조 (IPC 규약)

Frontend와 Backend가 공유하는 **유일한 통신 채널**. 이 구조가 곧 프로토콜이다.

```
/output/{job_id}/
├── job.json                          # Job 메타데이터 (Backend 기록, Frontend 읽기)
├── status.json                       # 처리 진행 상황 (Backend 갱신, Frontend 폴링)
├── pages/
│   ├── page_001/
│   │   ├── layout.json               # 레이아웃 감지 결과 (단계 1 산출물)
│   │   ├── classification.json       # 영역 분류 결과 (단계 2 산출물)
│   │   ├── page.md                   # 최종 Markdown (단계 3 산출물)
│   │   └── images/
│   │       ├── block_003_figure.png   # 그림 영역 크롭
│   │       ├── block_007_formula.png  # 수식 영역 크롭
│   │       └── block_012_divider.png  # 구분선 크롭
│   ├── page_002/
│   │   ├── layout.json
│   │   ├── classification.json
│   │   ├── page.md
│   │   └── images/
│   └── ...
└── result/
    ├── full_document.md              # 전체 병합 Markdown
    └── images/                       # 전체 이미지 (상대경로 보정됨)
```

---

## 3. 파일 스키마 정의

### 3.1 `job.json` — Job 메타데이터

```jsonc
{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "created_at": "2026-03-27T10:30:00+09:00",
  "pdf_path": "/Users/randy/Documents/textbook.pdf",
  "total_pages": 245,
  "settings": {
    "dpi": 300,                    // 렌더링 해상도
    "languages": ["ko", "en"],     // OCR 언어
    "recognition_level": "accurate", // "fast" | "accurate"
    "image_format": "png",         // 크롭 이미지 포맷
    "confidence_threshold": 0.6,   // 이 값 미만이면 이미지 폴백
    "exclude_header_footer": true, // header/footer 자동 제외
    "header_margin_ratio": 0.08,   // 상단 8% 영역을 header로 간주
    "footer_margin_ratio": 0.06    // 하단 6% 영역을 footer로 간주
  }
}
```

### 3.2 `status.json` — 진행 상황

Backend가 페이지 처리할 때마다 갱신. Frontend는 이 파일을 FileMonitor(FSEvents)로 감시.

```jsonc
{
  "state": "processing",  // "queued" | "processing" | "completed" | "failed"
  "current_page": 42,
  "total_pages": 245,
  "current_step": "ocr",  // "layout" | "classification" | "ocr" | "assembly"
  "pages_completed": [1, 2, 3, ..., 41],
  "pages_failed": [],
  "error": null,           // 에러 발생 시 메시지
  "updated_at": "2026-03-27T10:32:15+09:00"
}
```

### 3.3 `layout.json` — 레이아웃 감지 결과 (단계 1 산출물)

```jsonc
{
  "page_number": 1,
  "page_size": { "width": 2480, "height": 3508 },  // 픽셀 (300 DPI 기준 A4)
  "blocks": [
    {
      "id": "block_001",
      "bounding_box": {
        "x": 185,        // 왼쪽 상단 X (픽셀)
        "y": 120,        // 왼쪽 상단 Y (픽셀)
        "width": 2110,
        "height": 85
      },
      "normalized_box": {
        "x": 0.0746,     // 정규화 좌표 (0~1) — Vision 호환
        "y": 0.0342,
        "width": 0.8508,
        "height": 0.0242
      },
      "detection_confidence": 0.95,
      "estimated_font_height": 42,    // 픽셀 단위 추정 글자 높이
      "text_line_count": 1,           // 해당 블록 내 텍스트 라인 수 추정
      "position_zone": "body"         // "header" | "body" | "footer" | "margin"
    }
    // ... 더 많은 블록
  ],
  "reading_order": ["block_003", "block_004", "block_001", ...],
  "detected_columns": 1,  // 감지된 컬럼 수 (1 또는 2)
  "median_font_height": 28,  // 페이지 내 본문 기준 폰트 높이 중앙값
  "processed_at": "2026-03-27T10:31:02+09:00"
}
```

### 3.4 `classification.json` — 영역 분류 결과 (단계 2 산출물)

```jsonc
{
  "page_number": 1,
  "blocks": [
    {
      "id": "block_001",
      "type": "heading",        // 분류 결과 (아래 BlockType 참조)
      "heading_level": 1,       // type이 heading일 때만
      "action": "ocr",          // "ocr" | "image" | "skip"
      "reason": "font_height_ratio=1.8, position=top_isolated",
      "confidence": 0.92
    },
    {
      "id": "block_003",
      "type": "paragraph",
      "action": "ocr",
      "reason": "confidence=0.94, normal_text",
      "confidence": 0.94
    },
    {
      "id": "block_007",
      "type": "formula",
      "action": "image",
      "reason": "special_char_ratio=0.45, confidence=0.31",
      "image_path": "images/block_007_formula.png",
      "confidence": 0.31
    },
    {
      "id": "block_012",
      "type": "divider",
      "action": "image",
      "reason": "thin_horizontal_block, height<5px_ratio",
      "image_path": "images/block_012_divider.png",
      "confidence": 0.88
    },
    {
      "id": "block_015",
      "type": "header",
      "action": "skip",
      "reason": "position_zone=header, repeated_across_pages",
      "confidence": 0.96
    }
  ],
  "processed_at": "2026-03-27T10:31:05+09:00"
}
```

#### BlockType 열거형

```
heading       — 제목 (heading_level: 1~3)
paragraph     — 본문 텍스트
list_item     — 목록 항목 (bullet 또는 numbered)
table         — 표
formula       — 수식
figure        — 그림/도표
caption       — 캡션 텍스트
divider       — 구분선/수평선
header        — 페이지 헤더 (반복 텍스트)
footer        — 페이지 푸터
page_number   — 페이지 번호
code          — 코드 블록
footnote      — 각주
unknown       — 분류 불가 (이미지 폴백)
```

### 3.5 `page.md` — 최종 Markdown (단계 3 산출물)

```markdown
# 제3장 미적분의 기초

미적분학은 변화율과 누적량을 다루는 수학의 한 분야이다.
17세기에 아이작 뉴턴과 고트프리트 라이프니츠에 의해 독립적으로 발전하였다.

## 3.1 극한의 개념

함수의 극한은 다음과 같이 정의된다.

![수식](images/block_007_formula.png)

위 정의에서 입실론과 델타는 각각 오차의 범위를 나타낸다.

![구분선](images/block_012_divider.png)

**예제 3.1** 다음 극한값을 구하시오.

![수식](images/block_015_formula.png)
```

---

## 4. Backend 상세 설계

### 4.1 개요

- **형태**: Swift CLI Executable (SPM Package)
- **실행 방식**: Frontend에서 `Process`로 spawn
- **인자**: `scanflow-backend --pdf <path> --output <dir> [--pages 1-10] [--config job.json]`
- **종료 코드**: 0 = 성공, 1 = 부분 실패, 2 = 치명적 오류

### 4.2 패키지 구조

```
ScanFlowBackend/
├── Package.swift
├── Sources/
│   └── ScanFlowBackend/
│       ├── main.swift                          # CLI 진입점, ArgumentParser
│       │
│       ├── Core/
│       │   ├── Job.swift                       # Job, JobSettings 모델
│       │   ├── Status.swift                    # Status 모델 + 파일 갱신 로직
│       │   ├── Pipeline.swift                  # 3단계 파이프라인 오케스트레이터
│       │   └── FileOutputManager.swift         # 작업 디렉토리 생성/관리
│       │
│       ├── Models/
│       │   ├── BoundingBox.swift               # 바운딩 박스 (pixel + normalized)
│       │   ├── LayoutBlock.swift               # 레이아웃 블록 모델
│       │   ├── ClassifiedBlock.swift           # 분류된 블록 모델
│       │   └── BlockType.swift                 # BlockType 열거형
│       │
│       ├── Stage1_Layout/
│       │   ├── LayoutDetector.swift            # 레이아웃 감지 진입점
│       │   ├── VisionTextDetector.swift        # Vision VNRecognizeTextRequest 래퍼
│       │   ├── BlockClusterer.swift            # 인접 바운딩 박스 클러스터링
│       │   ├── ReadingOrderSorter.swift        # 읽기 순서 결정
│       │   ├── ColumnDetector.swift            # 단/다단 감지
│       │   └── LayoutResult.swift              # layout.json 직렬화
│       │
│       ├── Stage2_Classification/
│       │   ├── BlockClassifier.swift           # 영역 분류 진입점
│       │   ├── Rules/
│       │   │   ├── HeadingRule.swift            # 제목 판별 규칙
│       │   │   ├── HeaderFooterRule.swift       # Header/Footer 판별
│       │   │   ├── PageNumberRule.swift         # 페이지 번호 판별
│       │   │   ├── FormulaRule.swift            # 수식 후보 판별
│       │   │   ├── DividerRule.swift            # 구분선 판별
│       │   │   ├── TableRule.swift              # 표 후보 판별
│       │   │   ├── FigureRule.swift             # 그림 영역 판별
│       │   │   └── ClassificationRule.swift     # Rule 프로토콜
│       │   ├── ImageCropper.swift              # 이미지 영역 크롭 & 저장
│       │   └── ClassificationResult.swift      # classification.json 직렬화
│       │
│       ├── Stage3_OCR/
│       │   ├── OCRProcessor.swift              # OCR 진입점
│       │   ├── VisionOCREngine.swift           # Vision .accurate OCR 래퍼
│       │   ├── TextPostProcessor.swift         # 후처리 (줄 병합, 하이픈 처리)
│       │   └── MarkdownAssembler.swift         # 최종 Markdown 조립
│       │
│       └── Utilities/
│           ├── PDFRenderer.swift               # PDFKit 페이지 → CGImage
│           ├── ImageUtils.swift                # 이미지 크롭/리사이즈/저장
│           └── Logger.swift                    # 로깅 유틸리티
│
├── Tests/
│   └── ScanFlowBackendTests/
│       ├── LayoutDetectorTests.swift
│       ├── BlockClassifierTests.swift
│       ├── OCRProcessorTests.swift
│       ├── MarkdownAssemblerTests.swift
│       └── Fixtures/                          # 테스트용 PDF/이미지
│
└── Resources/
    └── default_config.json
```

### 4.3 의존성

```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0"),
    .package(url: "https://github.com/apple/swift-log", from: "1.5.0"),
]
```

Vision, PDFKit, CoreImage — 시스템 프레임워크 (import만 하면 됨). 서드파티 최소화.

### 4.4 파이프라인 상세

#### 4.4.1 단계 1: 레이아웃 감지 (`Stage1_Layout/`)

**목적**: 페이지 내 모든 텍스트/비텍스트 영역의 위치를 감지하고, 읽기 순서를 결정한다.

**입력**: PDF 페이지 이미지 (CGImage, 300 DPI)
**출력**: `layout.json`

**처리 흐름**:

```
CGImage
  │
  ▼
VisionTextDetector
  │ VNRecognizeTextRequest (.fast)
  │ → [VNRecognizedTextObservation]
  │   각 observation에서:
  │     - boundingBox (정규화 좌표 0~1)
  │     - 픽셀 좌표로 변환
  │     - 텍스트 라인 수 추정
  │
  ▼
BlockClusterer
  │ 인접 바운딩 박스 병합:
  │   1. Y좌표 기준 정렬
  │   2. 수직 간격 < median_line_height × 1.5 → 같은 블록
  │   3. 수평 겹침 > 50% → 같은 블록
  │   4. 병합된 블록의 통합 바운딩 박스 계산
  │
  ▼
ColumnDetector
  │ 컬럼 감지:
  │   1. 모든 블록의 X 중심점 수집
  │   2. K-means (k=1,2)로 클러스터링
  │   3. 실루엣 점수 비교 → 1단 or 2단 결정
  │   4. 2단인 경우 컬럼 경계 X좌표 기록
  │
  ▼
ReadingOrderSorter
  │ 읽기 순서 결정:
  │   - 1단: Y좌표 오름차순 단순 정렬
  │   - 2단: 좌측 컬럼(Y순) → 우측 컬럼(Y순)
  │   - 페이지 상단 전체폭 블록은 컬럼보다 먼저
  │
  ▼
LayoutResult → layout.json 저장
```

**주요 알고리즘 상세**:

**BlockClusterer — 블록 병합**:

```
입력: observations = [(bbox, text), ...]
정렬: Y 오름차순

for each obs in observations:
    if 기존 블록 중 병합 가능한 것이 있으면:
        조건: |obs.y - block.bottom| < threshold
              AND obs.x 범위가 block.x 범위와 50% 이상 겹침
        → block에 obs 추가, block bbox 확장
    else:
        → 새 블록 생성

threshold = median(모든 obs의 높이) × 1.5
```

**ColumnDetector — 2단 조판 감지**:

```
입력: blocks = [LayoutBlock, ...]
centerXs = blocks.map { $0.bbox.midX }

// K=1 시도
variance_1 = var(centerXs)

// K=2 시도 (간단한 k-means)
(cluster1, cluster2) = kmeans(centerXs, k=2)
gap = |mean(cluster1) - mean(cluster2)|

if gap > pageWidth × 0.25 AND
   min(count(cluster1), count(cluster2)) > totalBlocks × 0.2:
    → 2단
else:
    → 1단
```

#### 4.4.2 단계 2: 영역 분류 (`Stage2_Classification/`)

**목적**: 각 블록이 어떤 문서 요소인지 분류하고, OCR 대상인지 이미지 폴백인지 결정한다.

**입력**: `layout.json` + 원본 페이지 이미지
**출력**: `classification.json` + 크롭 이미지들

**분류 규칙 체인** (우선순위 순):

```
ClassificationRule 프로토콜:
  func classify(block: LayoutBlock, context: PageContext) -> ClassificationResult?

규칙 체인 (순서대로 적용, 첫 매칭 승):
  1. HeaderFooterRule
  2. PageNumberRule
  3. DividerRule
  4. HeadingRule
  5. FormulaRule
  6. FigureRule
  7. TableRule
  8. → 기본값: paragraph (OCR)
```

**각 규칙 상세**:

**1. HeaderFooterRule**:
```
조건 (Header):
  - block.normalized_box.y < header_margin_ratio (기본 0.08)
  - 이전/이후 페이지에 동일 텍스트 존재 (반복 텍스트 감지)
    → 첫 페이지 처리 시에는 위치만으로 판단
    → 3페이지 이상 처리 후 반복 텍스트 DB로 재검증
조건 (Footer):
  - block.normalized_box.maxY > (1 - footer_margin_ratio) (기본 0.94)
  - 동일 반복 텍스트 검사
결과:
  action = "skip"
```

**2. PageNumberRule**:
```
조건:
  - position_zone == "footer" (하단 영역)
  - 텍스트가 숫자 1~4자리 (정규식: ^\d{1,4}$)
  - 블록 내 텍스트 라인 1줄
  - 페이지 하단 중앙 또는 좌/우 끝 위치
결과:
  action = "skip"
```

**3. DividerRule**:
```
조건:
  - 블록 높이 < median_font_height × 0.3
  - 블록 너비 > 페이지 너비 × 0.3
  - 종횡비 (width/height) > 15
  - OR: 텍스트가 반복 문자 ("---", "===", "___", "···")
결과:
  action = "image"
  → ImageCropper로 크롭하여 divider 이미지 저장
  → Markdown에서 --- (horizontal rule)로 대체 가능 여부 판단
    → 가능하면 action = "markdown_hr" (이미지 대신 ---)
```

**4. HeadingRule**:
```
조건:
  - block.estimated_font_height > median_font_height × 1.3
  - heading_level 결정:
    - > median × 2.0 → level 1
    - > median × 1.5 → level 2
    - > median × 1.3 → level 3
  - 보조 신호:
    - 블록 내 텍스트 1~2줄
    - 페이지 상단에 단독 위치
    - 이전 블록과 간격이 큼
결과:
  action = "ocr"
  type = "heading"
  heading_level = 1|2|3
```

**5. FormulaRule**:
```
조건 (Vision .fast로 빠른 텍스트 인식 후 판단):
  - OCR confidence < confidence_threshold (기본 0.6)
  - 특수문자 비율 > 30% (∫, Σ, √, ≤, ≥, ∞, ∂, α-ω 등)
  - OR: 텍스트 내 위첨자/아래첨자 패턴 감지 실패
  - OR: 줄 높이가 불균일 (분수 등의 신호)
결과:
  action = "image"
  → ImageCropper로 크롭, 약간의 패딩(10px) 추가
```

**6. FigureRule**:
```
조건:
  - Vision 텍스트 감지에서 해당 영역에 텍스트가 거의 없음
    (텍스트 커버리지 < 10%)
  - 블록 크기가 큼 (면적 > 페이지 면적의 5%)
  - 이미지 엔트로피가 높음 (텍스트가 아닌 그래픽 신호)
결과:
  action = "image"
  → ImageCropper로 크롭
  → 하단 인접 블록이 짧은 텍스트면 caption 후보로 태깅
```

**7. TableRule**:
```
조건:
  - 직선 감지: Core Image + VNDetectContoursRequest로 수평/수직 선분 탐지
  - OR: 텍스트 블록들이 격자 패턴으로 정렬
    (X좌표 클러스터 3개 이상 + Y좌표 클러스터 3개 이상)
결과 (간단한 표):
  action = "ocr"
  type = "table"
  → Stage 3에서 Markdown 표로 변환 시도
결과 (복잡한 표):
  action = "image"
  type = "table"
  → 병합 셀, 다중 헤더 등 감지 시 이미지 폴백
```

**ImageCropper 상세**:
```
입력: 원본 CGImage, BoundingBox, padding: Int = 10
처리:
  1. bbox를 padding만큼 확장 (페이지 경계 클리핑)
  2. CGImage.cropping(to:)로 크롭
  3. 배경 정리: 주변 여백이 단색(흰색)이면 트리밍
  4. PNG로 저장 (images/block_{id}_{type}.png)
  5. 저장된 상대 경로 반환
```

#### 4.4.3 단계 3: OCR & Markdown 조립 (`Stage3_OCR/`)

**목적**: 분류된 블록 중 `action = "ocr"` 블록에 대해 텍스트를 인식하고, 전체를 Markdown으로 조립한다.

**입력**: `classification.json` + 원본 페이지 이미지
**출력**: `page.md`

**VisionOCREngine 처리**:

```
VNRecognizeTextRequest 설정:
  - recognitionLevel = .accurate
  - recognitionLanguages = settings.languages  // ["ko", "en"]
  - usesLanguageCorrection = true
  - 개별 블록 영역만 크롭 후 OCR (전체 페이지 대신)
    → 성능 개선 + 영역별 독립 처리

반환:
  - 인식된 텍스트 (줄 단위)
  - 줄별 confidence
  - 줄별 바운딩 박스
```

**TextPostProcessor 처리**:

```
1. 줄 병합:
   - 같은 블록 내 연속 줄 → 공백으로 이어붙임
   - 하이픈 줄바꿈 처리: "micro-\n" + "scope" → "microscope"
   - 단, 한국어는 하이픈 줄바꿈 없으므로 언어별 분기

2. 특수 문자 정리:
   - 리거처(fi, fl 등) 정규화
   - 인용부호 통일 (" " → ", ' ' → ')
   - 불필요한 공백 정리

3. 단락 구분:
   - 블록 내에서 줄 간격이 넓어지는 지점 → 단락 분리 (\n\n)
```

**MarkdownAssembler 처리**:

```
입력: classification.json의 reading_order 순서대로 블록 처리

for blockId in reading_order:
    block = classification[blockId]

    switch (block.type, block.action):
        case (.heading, .ocr):
            let prefix = String(repeating: "#", count: block.heading_level)
            output += "\(prefix) \(ocrText)\n\n"

        case (.paragraph, .ocr):
            output += "\(ocrText)\n\n"

        case (.list_item, .ocr):
            output += "- \(ocrText)\n"

        case (.table, .ocr):
            output += buildMarkdownTable(block)  // X좌표 클러스터링 기반
            output += "\n"

        case (.formula, .image):
            output += "![수식](\(block.image_path))\n\n"

        case (.figure, .image):
            output += "![그림](\(block.image_path))\n\n"
            if let caption = block.associated_caption:
                output += "*\(caption)*\n\n"

        case (.divider, .image):
            output += "---\n\n"    // Markdown HR로 대체

        case (.caption, .ocr):
            output += "*\(ocrText)*\n\n"

        case (.footnote, .ocr):
            footnotes.append(ocrText)
            output += "[^\(footnoteIndex)]\n"

        case (_, .skip):
            continue  // header, footer, page_number

        case (.unknown, .image):
            output += "![영역](\(block.image_path))\n\n"

// 각주가 있으면 페이지 끝에 추가
if !footnotes.isEmpty:
    output += "\n---\n"
    for (i, note) in footnotes:
        output += "[^\(i)]: \(note)\n"
```

**표 변환 상세 (buildMarkdownTable)**:

```
1. 표 영역 내 OCR 결과에서 모든 텍스트 조각 수집
2. X좌표 클러스터링 → 열 경계 결정
   - 텍스트 조각들의 X 시작점을 클러스터링
   - 클러스터 수 = 열 수
3. Y좌표 클러스터링 → 행 경계 결정
4. 각 셀에 텍스트 매핑
5. 첫 행을 헤더로 간주

출력 예:
| 항목 | 수량 | 가격 |
|------|------|------|
| 사과 | 5    | 3000 |
| 배   | 3    | 5000 |
```

### 4.5 CLI 인터페이스

```
USAGE: scanflow-backend <pdf-path> <output-dir> [options]

ARGUMENTS:
  <pdf-path>              입력 PDF 파일 경로
  <output-dir>            출력 디렉토리 경로

OPTIONS:
  --pages <range>         처리할 페이지 범위 (예: "1-10", "5,8,12-15")
                          기본값: 전체 페이지
  --config <path>         설정 JSON 파일 경로 (job.json 형식의 settings 부분)
  --dpi <int>             렌더링 DPI (기본: 300)
  --languages <langs>     OCR 언어, 쉼표 구분 (기본: "ko,en")
  --confidence <float>    이미지 폴백 임계값 (기본: 0.6)
  --verbose               상세 로그 출력
  --help                  도움말 표시
```

**stdout/stderr 규약**:
- stdout: JSON Lines 형식의 이벤트 로그 (Frontend에서 선택적으로 파싱 가능)
- stderr: 에러 메시지
- 주요 통신은 파일 시스템을 통해 이루어지므로 stdout은 보조적

```jsonc
// stdout 이벤트 예시 (한 줄에 하나씩)
{"event":"page_start","page":1,"timestamp":"..."}
{"event":"stage_complete","page":1,"stage":"layout","timestamp":"..."}
{"event":"stage_complete","page":1,"stage":"classification","timestamp":"..."}
{"event":"stage_complete","page":1,"stage":"ocr","timestamp":"..."}
{"event":"page_complete","page":1,"timestamp":"..."}
```

---

## 5. Frontend 상세 설계

### 5.1 개요

- **프레임워크**: SwiftUI (macOS 13+ / iOS 17+ 호환 목표)
- **역할**: PDF 표시, 레이아웃 오버레이, Markdown 프리뷰, Backend 프로세스 관리
- **Backend 의존성**: 파일 시스템만 (직접 import 없음)

### 5.2 프로젝트 구조

```
ScanFlowApp/
├── ScanFlowApp.swift                   # @main App 진입점
├── ContentView.swift                   # 메인 Split View
│
├── Models/
│   ├── SharedModels/                   # Backend와 공유하는 JSON 모델
│   │   ├── LayoutBlock.swift           # layout.json 파싱용
│   │   ├── ClassifiedBlock.swift       # classification.json 파싱용
│   │   ├── JobStatus.swift             # status.json 파싱용
│   │   └── BlockType.swift             # 블록 타입 열거형
│   ├── AppState.swift                  # 앱 전체 상태
│   └── PageState.swift                 # 페이지별 상태
│
├── Views/
│   ├── Sidebar/
│   │   └── PageThumbnailList.swift     # 페이지 목록 (썸네일)
│   │
│   ├── PDFPane/
│   │   ├── PDFPageView.swift           # PDF 단일 페이지 렌더링
│   │   ├── LayoutOverlayView.swift     # 레이아웃 블록 오버레이 (반투명 사각형)
│   │   └── BlockTypeColorMap.swift     # 블록 타입별 색상 매핑
│   │
│   ├── MarkdownPane/
│   │   ├── MarkdownPreviewView.swift   # Markdown 렌더링 뷰
│   │   ├── MarkdownSourceView.swift    # 원본 Markdown 텍스트 뷰 (편집 가능)
│   │   └── MarkdownToggle.swift        # 프리뷰 ↔ 소스 토글
│   │
│   ├── Toolbar/
│   │   ├── ProcessingToolbar.swift     # 변환 시작/중지/재시도
│   │   ├── ProgressIndicator.swift     # 진행률 표시
│   │   └── SettingsPanel.swift         # DPI, 언어, 임계값 설정
│   │
│   └── Common/
│       ├── SplitContentView.swift      # 좌우 분할 뷰
│       └── EmptyStateView.swift        # 파일 미선택 시 안내
│
├── Services/
│   ├── BackendProcessManager.swift     # Process spawn/kill/monitor
│   ├── FileWatcher.swift               # FSEvents 기반 파일 감시
│   ├── OutputDirectoryReader.swift     # 작업 디렉토리 파싱
│   └── PDFDocumentLoader.swift         # PDFKit 문서 로딩
│
└── Resources/
    └── Assets.xcassets
```

### 5.3 화면 레이아웃

```
┌──────────────────────────────────────────────────────────────────┐
│  Toolbar: [PDF 열기] [변환 시작 ▶] [설정 ⚙] ────── [42/245] ████░░ │
├────────┬───────────────────────┬─────────────────────────────────┤
│        │                       │                                 │
│  Page  │     PDF 페이지 뷰      │      Markdown 프리뷰/소스        │
│  List  │                       │                                 │
│        │  ┌─ ─ ─ ─ ─ ─ ─ ─┐   │  # 제3장 미적분의 기초            │
│  [p1]  │  │  heading (파랑)  │   │                                 │
│  [p2]  │  └─ ─ ─ ─ ─ ─ ─ ─┘   │  미적분학은 변화율과 누적량을...   │
│  [p3]  │  ┌─ ─ ─ ─ ─ ─ ─ ─┐   │                                 │
│  [p4]● │  │ paragraph (초록) │   │  ## 3.1 극한의 개념              │
│  [p5]  │  └─ ─ ─ ─ ─ ─ ─ ─┘   │                                 │
│  ...   │  ┌─ ─ ─ ─ ─┐         │  ![수식](images/block_007.png)  │
│        │  │formula(빨강)│        │                                 │
│        │  └─ ─ ─ ─ ─┘         │  [소스] [프리뷰]                  │
│        │                       │                                 │
├────────┴───────────────────────┴─────────────────────────────────┤
│  Status: 페이지 42 처리 중 — OCR 단계 │ 예상 남은 시간: 3분 24초    │
└──────────────────────────────────────────────────────────────────┘
```

### 5.4 주요 컴포넌트 상세

#### 5.4.1 BackendProcessManager

```swift
/// Backend CLI 프로세스의 생명주기를 관리한다.
/// Frontend에서 Backend를 호출하는 유일한 접점.
final class BackendProcessManager: ObservableObject {
    @Published var isRunning: Bool = false
    @Published var exitCode: Int32?

    private var process: Process?

    /// Backend 프로세스를 시작한다.
    /// - Parameters:
    ///   - pdfPath: 입력 PDF 파일 경로
    ///   - outputDir: 출력 디렉토리 경로
    ///   - settings: 변환 설정
    func start(pdfPath: URL, outputDir: URL, settings: JobSettings) { ... }

    /// 실행 중인 Backend 프로세스를 중단한다.
    func stop() { ... }

    /// Backend 실행 파일의 경로를 반환한다.
    /// - 개발: Build Products 내 경로
    /// - 배포: App Bundle의 Resources 또는 별도 Helper
    private var executableURL: URL { ... }
}
```

**Backend 실행 파일 번들링 전략**:
- 개발 시: Xcode Workspace에 Backend SPM 패키지 포함, Build Phase에서 빌드
- 배포 시: App Bundle의 `Contents/Helpers/scanflow-backend`에 포함
- iOS 포팅 시: CLI 프로세스 대신 in-process Framework로 전환 (동일 코드, 다른 진입점)

#### 5.4.2 FileWatcher

```swift
/// FSEvents를 사용하여 작업 디렉토리의 파일 변경을 감시한다.
/// 새 파일이 생성되면 해당 이벤트를 발행한다.
final class FileWatcher: ObservableObject {
    @Published var lastEvent: FileEvent?

    /// 감시할 디렉토리를 설정하고 감시를 시작한다.
    func watch(directory: URL) { ... }

    /// 감시를 중단한다.
    func stop() { ... }
}

enum FileEvent {
    case statusUpdated(JobStatus)
    case layoutReady(pageNumber: Int)
    case classificationReady(pageNumber: Int)
    case markdownReady(pageNumber: Int)
}
```

**감시 전략**:
```
감시 대상:
  - status.json → 전체 진행률 갱신
  - pages/page_NNN/layout.json → 해당 페이지 오버레이 표시
  - pages/page_NNN/classification.json → 블록 색상 업데이트
  - pages/page_NNN/page.md → Markdown 패널 갱신

폴링 간격: FSEvents (macOS) / DispatchSource (iOS 호환)
  - macOS: FSEventsStreamCreate + latency 0.3초
  - iOS 대비: DispatchSource.makeFileSystemObjectSource도 준비
```

#### 5.4.3 LayoutOverlayView

PDF 페이지 위에 반투명 사각형으로 감지된 블록을 표시한다.

```swift
/// PDF 페이지 위에 layout.json의 블록들을 오버레이로 표시한다.
struct LayoutOverlayView: View {
    let blocks: [LayoutBlock]
    let classifications: [ClassifiedBlock]?  // 있으면 타입별 색상, 없으면 기본 색상
    let pageSize: CGSize

    var body: some View {
        GeometryReader { geo in
            ForEach(blocks) { block in
                let rect = convertToViewCoordinates(
                    block.normalizedBox, in: geo.size
                )
                Rectangle()
                    .stroke(color(for: block), lineWidth: 2)
                    .fill(color(for: block).opacity(0.15))
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .overlay(blockLabel(block), alignment: .topLeading)
            }
        }
    }
}
```

**블록 타입별 색상 매핑**:

```
heading      → #4A90D9 (파랑)     paragraph  → #7BC67E (초록)
formula      → #E74C3C (빨강)     table      → #F5A623 (주황)
figure       → #9B59B6 (보라)     caption    → #95A5A6 (회색)
divider      → #BDC3C7 (연회색)   header     → #E8E8E8 (흐린 회색)
footer       → #E8E8E8 (흐린 회색) page_number → #E8E8E8
list_item    → #2ECC71 (연초록)   footnote   → #8E8E93 (중회색)
unknown      → #E67E22 (진주황)
```

#### 5.4.4 MarkdownPreviewView

```swift
/// Markdown 문자열을 렌더링하여 표시한다.
/// 이미지 참조(![](path))는 로컬 파일에서 로드한다.
struct MarkdownPreviewView: View {
    let markdownText: String
    let basePath: URL  // 이미지 상대 경로의 기준 디렉토리

    var body: some View {
        ScrollView {
            // macOS: AttributedString + SwiftUI Text
            // 이미지: AsyncImage(url: basePath.appending(path: imagePath))
        }
    }
}
```

**Markdown 렌더링 전략**:
- 1차: Swift의 `AttributedString(markdown:)` 사용 (기본 지원)
- 이미지 처리: `![alt](path)` 패턴을 파싱하여 로컬 이미지 인라인 표시
- 테이블: `AttributedString`이 테이블을 지원하지 않으므로 커스텀 뷰로 렌더링
- 대안: WKWebView + CSS로 렌더링 (더 완전하지만 iOS 호환 시 주의)

### 5.5 iOS 포팅 대비 사항

| 항목 | macOS 현재 | iOS 포팅 시 변경 |
|------|-----------|----------------|
| Backend 실행 | `Process` spawn | In-process Framework (async Task) |
| 파일 감시 | FSEvents | DispatchSource / 직접 폴링 |
| PDF 열기 | `NSOpenPanel` | `.fileImporter` modifier |
| Split View | `NavigationSplitView` | `NavigationSplitView` (동일) |
| 파일 저장 | 로컬 디렉토리 | App Sandbox / iCloud Container |
| Markdown 렌더링 | `WKWebView` or `AttributedString` | 동일 (WKWebView 사용 가능) |

**핵심 포팅 전략**: Backend를 CLI에서 Framework로 전환

```
macOS:  App → Process("scanflow-backend") → 파일 시스템
iOS:    App → ScanFlowEngine.framework.process() → 파일 시스템 (동일 구조)
```

Backend 코드 자체는 변경 없음. `main.swift`의 CLI 파싱 부분만 Framework 진입점으로 대체.

```swift
// Backend Framework 진입점 (iOS용)
public final class ScanFlowEngine {
    public func process(
        pdfPath: URL,
        outputDir: URL,
        settings: JobSettings,
        progressHandler: @escaping (JobStatus) -> Void
    ) async throws { ... }
}
```

---

## 6. SharedModels 패키지

Frontend와 Backend가 **공유하는 데이터 모델**. 별도 SPM 패키지로 분리.

```
ScanFlowShared/
├── Package.swift
└── Sources/
    └── ScanFlowShared/
        ├── BoundingBox.swift
        ├── NormalizedBox.swift
        ├── LayoutBlock.swift
        ├── ClassifiedBlock.swift
        ├── BlockType.swift
        ├── JobSettings.swift
        ├── JobStatus.swift
        └── PageResult.swift
```

모든 모델은 `Codable`, `Sendable`, `Identifiable` 준수.

---

## 7. 개발 단계 & 일정

### Phase 1: 프로젝트 셋업 & 기본 골격 (1주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| Xcode Workspace 생성 (App + Backend + Shared) | 빌드 가능한 프로젝트 | P0 |
| SharedModels 패키지 작성 | 모든 JSON 스키마 모델 | P0 |
| 작업 디렉토리 구조 생성 로직 | FileOutputManager | P0 |
| Backend CLI 골격 (ArgumentParser) | 인자 파싱 + 빈 파이프라인 | P0 |
| Frontend 기본 UI (Split View + 빈 패널) | 레이아웃 확인 | P0 |

### Phase 2: Backend — 레이아웃 감지 (1~2주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| PDFRenderer: PDF → CGImage | 페이지 이미지 | P0 |
| VisionTextDetector: 텍스트 영역 감지 | 바운딩 박스 목록 | P0 |
| BlockClusterer: 블록 병합 | 병합된 블록 | P0 |
| ColumnDetector: 단/다단 감지 | 컬럼 수 + 경계 | P1 |
| ReadingOrderSorter: 읽기 순서 | 정렬된 블록 ID | P0 |
| layout.json 출력 | 파일 저장 검증 | P0 |

### Phase 3: Frontend — PDF 뷰 & 오버레이 (1주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| PDF 파일 열기 (NSOpenPanel) | 파일 선택 | P0 |
| PDF 페이지 렌더링 (PDFKit) | 좌측 패널 | P0 |
| 페이지 썸네일 목록 | 사이드바 | P1 |
| FileWatcher 구현 | 파일 변경 감지 | P0 |
| LayoutOverlayView | 블록 오버레이 표시 | P0 |
| BackendProcessManager | 프로세스 관리 | P0 |

### Phase 4: Backend — 영역 분류 (1~2주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| ClassificationRule 프로토콜 설계 | Rule 인터페이스 | P0 |
| HeaderFooterRule | Header/Footer 제외 | P0 |
| PageNumberRule | 페이지 번호 제외 | P0 |
| HeadingRule | 제목 감지 + 레벨 | P0 |
| FormulaRule | 수식 → 이미지 | P0 |
| DividerRule | 구분선 처리 | P1 |
| FigureRule | 그림 감지 | P1 |
| TableRule | 표 감지 | P1 |
| ImageCropper | 이미지 크롭 & 저장 | P0 |
| classification.json 출력 | 파일 저장 | P0 |

### Phase 5: Backend — OCR & Markdown 생성 (1~2주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| VisionOCREngine (.accurate) | 텍스트 인식 | P0 |
| TextPostProcessor | 줄 병합, 하이픈, 정리 | P0 |
| MarkdownAssembler (기본 타입) | heading, paragraph, image | P0 |
| MarkdownAssembler (표) | 표 → Markdown 표 | P1 |
| MarkdownAssembler (각주) | 각주 처리 | P2 |
| page.md 출력 | 파일 저장 | P0 |
| 전체 문서 병합 (full_document.md) | 최종 산출물 | P1 |

### Phase 6: Frontend — Markdown 프리뷰 & 통합 (1주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| MarkdownPreviewView | 우측 패널 렌더링 | P0 |
| 로컬 이미지 인라인 표시 | 이미지 임베드 | P0 |
| MarkdownSourceView (편집 가능) | 소스 보기/편집 | P1 |
| 프리뷰 ↔ 소스 토글 | 토글 버튼 | P1 |
| 분류 타입별 오버레이 색상 | 색상 코딩 | P0 |
| 진행률 표시 | ProgressIndicator | P0 |
| 설정 패널 | SettingsPanel | P1 |

### Phase 7: 품질 개선 & 최적화 (1~2주)

| Task | 산출물 | 우선순위 |
|------|--------|---------|
| Header/Footer 반복 텍스트 DB | 정확도 향상 | P1 |
| 2단 조판 테스트 & 튜닝 | 다단 지원 | P1 |
| 한국어 OCR 정확도 검증 & 튜닝 | 품질 리포트 | P0 |
| 대용량 PDF 성능 최적화 | 메모리/속도 | P1 |
| 에러 핸들링 강화 | 실패 복구 | P1 |
| 단위 테스트 작성 | 테스트 커버리지 60%+ | P1 |
| 통합 테스트 (다양한 PDF 샘플) | 테스트 리포트 | P0 |

### 총 예상 일정

```
Phase 1: 프로젝트 셋업          1주
Phase 2: 레이아웃 감지          1~2주
Phase 3: Frontend PDF 뷰       1주
Phase 4: 영역 분류              1~2주
Phase 5: OCR & Markdown        1~2주
Phase 6: Markdown 프리뷰       1주
Phase 7: 품질 & 최적화          1~2주
─────────────────────────────────
합계                            7~12주
```

---

## 8. 기술 리스크 & 대응

| 리스크 | 영향도 | 대응 |
|--------|--------|------|
| 한국어 OCR 정확도 부족 | 높음 | Google ML Kit 대안 검토, confidence 임계값 조정 |
| 2단 조판 읽기 순서 오류 | 중간 | 사용자 수동 교정 기능 추가 (Phase 7) |
| 대용량 PDF 메모리 부족 | 중간 | 페이지 단위 처리, autorelease pool 활용 |
| 복잡한 표 인식 실패 | 중간 | 이미지 폴백으로 안전하게 처리 (설계상 해결) |
| FSEvents → iOS 포팅 | 낮음 | DispatchSource 추상화 레이어 미리 준비 |
| Process spawn → iOS 불가 | 낮음 | Framework 전환 설계 이미 포함 |

---

## 9. 테스트 전략

### 9.1 테스트 PDF 셋

| 분류 | 특성 | 검증 포인트 |
|------|------|-----------|
| 한국어 소설 | 단순 1단, 텍스트 위주 | 기본 OCR 정확도, 줄 병합 |
| 한국어 교재 | 제목/본문/수식/표 혼합 | 영역 분류, 수식 이미지 폴백 |
| 영문 논문 (2단) | 2단 조판, 수식, 참고문헌 | 컬럼 감지, 읽기 순서 |
| 스캔 품질 낮은 PDF | 기울어짐, 노이즈, 저해상도 | OCR 로버스트니스, confidence 폴백 |
| 표가 많은 보고서 | 복잡한 표, 병합 셀 | 표 인식, 이미지 폴백 |

### 9.2 자동화 테스트

```
Unit Tests:
  - BlockClusterer: 다양한 블록 배치 → 올바른 병합
  - ColumnDetector: 1단/2단 샘플 → 올바른 감지
  - 각 ClassificationRule: 엣지 케이스 커버
  - MarkdownAssembler: 블록 조합 → 올바른 Markdown 출력
  - TextPostProcessor: 하이픈 처리, 줄 병합

Integration Tests:
  - 실제 PDF → layout.json → classification.json → page.md
  - 각 테스트 PDF에 대한 Golden Output 비교

Visual Tests (수동):
  - 오버레이가 정확히 블록 위에 표시되는지
  - Markdown 프리뷰에서 이미지가 올바르게 렌더링되는지
```

---

## 10. 향후 확장 계획

| 기능 | 설명 | 예상 시기 |
|------|------|----------|
| iOS 포팅 | Framework 전환 + SwiftUI 공유 | v1.5 |
| 수식 LaTeX 변환 | Mathpix API 또는 Surya 서버 연동 | v2.0 |
| 사용자 교정 UI | Markdown 편집 → 재학습 데이터 | v2.0 |
| 일괄 변환 모드 | 폴더 내 모든 PDF 자동 변환 | v1.5 |
| Obsidian 내보내기 | Obsidian vault 구조로 직접 출력 | v1.5 |
| iCloud 동기화 | 변환 결과 기기 간 동기화 | v2.0 |
| 커스텀 ML 모델 | Core ML로 레이아웃 분류 모델 학습 | v3.0 |

---

## 부록 A: 좌표계 규약

```
Vision Framework:
  - 원점: 좌하단 (0,0)
  - 정규화: 0.0 ~ 1.0
  - Y축: 아래→위

PDFKit / CGImage:
  - 원점: 좌상단 (0,0)
  - Y축: 위→아래

변환 공식 (Vision → Pixel):
  pixelX = normalizedX × imageWidth
  pixelY = (1 - normalizedY - normalizedHeight) × imageHeight
  pixelWidth = normalizedWidth × imageWidth
  pixelHeight = normalizedHeight × imageHeight

모든 layout.json에는 양쪽 좌표 모두 기록하여 변환 오류를 방지한다.
```

## 부록 B: 용어 정의

| 용어 | 정의 |
|------|------|
| Block | 레이아웃 감지의 최소 단위. 하나 이상의 텍스트 라인 또는 비텍스트 영역 |
| Cluster | 인접 바운딩 박스를 병합한 그룹 |
| Reading Order | 사람이 읽는 순서대로 정렬된 블록 ID 목록 |
| Confidence | Vision OCR의 인식 신뢰도 (0.0~1.0) |
| Image Fallback | OCR 불가 영역을 이미지로 크롭하여 Markdown에 삽입하는 전략 |
| Job            | 하나의 PDF 변환 작업 단위                                  |
| Position Zone  | 블록의 페이지 내 위치 영역 (header/body/footer/margin)     |
