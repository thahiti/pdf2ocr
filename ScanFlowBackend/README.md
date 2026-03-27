# ScanFlow Backend

스캔된 PDF를 페이지 단위 Markdown으로 변환하는 CLI 도구.

OCR이 불가능한 영역(수식, 그림, 구분선 등)은 이미지로 크롭하여 Markdown에 임베드한다.

## 빌드 & 실행

```bash
# 빌드
swift build

# 실행
swift run scanflow-backend <pdf-path> <output-dir> [options]

# 예시
swift run scanflow-backend ~/Documents/textbook.pdf ./output --dpi 300 --languages ko,en --verbose
```

### CLI 옵션

| 옵션 | 기본값 | 설명 |
|------|--------|------|
| `<pdf-path>` | (필수) | 입력 PDF 파일 경로 |
| `<output-dir>` | (필수) | 출력 디렉토리 경로 |
| `--pages` | 전체 | 처리할 페이지 범위 (`"1-10"`, `"5,8,12-15"`) |
| `--config` | - | 설정 JSON 파일 경로 |
| `--dpi` | 300 | 렌더링 해상도 |
| `--languages` | `ko,en` | OCR 언어 (쉼표 구분) |
| `--confidence` | 0.6 | 이미지 폴백 임계값 (이 값 미만이면 이미지로 대체) |
| `--verbose` | false | 상세 로그 출력 |

### 종료 코드

| 코드 | 의미 |
|------|------|
| 0 | 성공 |
| 1 | 부분 실패 (일부 페이지 처리 실패) |
| 2 | 치명적 오류 |

## 테스트

```bash
swift test           # 전체 테스트 실행
swift test --verbose # 상세 출력
```

현재 **78개** 유닛 테스트가 17개 suite에 걸쳐 작성되어 있다.

## 아키텍처

### 3단계 파이프라인

```
PDF 페이지
  │
  ▼
┌─────────────────────────────────────┐
│  Stage 1: 레이아웃 감지              │
│                                     │
│  PDFRenderer → VisionTextDetector   │
│  → BlockClusterer → ColumnDetector  │
│  → ReadingOrderSorter              │
│                                     │
│  출력: layout.json                   │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  Stage 2: 영역 분류                  │
│                                     │
│  BlockClassifier (규칙 체인):        │
│    HeaderFooterRule → PageNumberRule │
│    → DividerRule → HeadingRule      │
│    → FormulaRule → FigureRule       │
│    → TableRule → (기본: paragraph)   │
│                                     │
│  ImageCropper (이미지 폴백 블록 크롭) │
│                                     │
│  출력: classification.json + images/ │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  Stage 3: OCR & Markdown 조립       │
│                                     │
│  VisionOCREngine (.accurate)        │
│  → TextPostProcessor               │
│  → MarkdownAssembler               │
│                                     │
│  출력: page.md                       │
└─────────────────────────────────────┘
```

각 단계의 산출물은 파일로 저장되며, Frontend는 이 파일을 감시하여 실시간으로 결과를 반영한다.

### 출력 디렉토리 구조

```
output/{job_id}/
├── job.json                    # Job 메타데이터
├── status.json                 # 처리 진행 상황 (Frontend 폴링 대상)
├── pages/
│   ├── page_001/
│   │   ├── layout.json         # 레이아웃 감지 결과
│   │   ├── classification.json # 영역 분류 결과
│   │   ├── page.md             # 최종 Markdown
│   │   └── images/
│   │       ├── block_003_figure.png
│   │       └── block_007_formula.png
│   ├── page_002/
│   │   └── ...
│   └── ...
└── result/
    ├── full_document.md        # 전체 병합 Markdown
    └── images/
```

## 패키지 구조

```
Sources/ScanFlowBackend/
├── main.swift                          # CLI 진입점 (AsyncParsableCommand)
│
├── Core/
│   ├── Job.swift                       # Job, JobSettings 모델
│   ├── Status.swift                    # JobStatus 상태 머신
│   ├── Pipeline.swift                  # 3단계 파이프라인 오케스트레이터
│   └── FileOutputManager.swift         # 작업 디렉토리 생성 및 파일 I/O
│
├── Models/
│   ├── BoundingBox.swift               # BoundingBox (픽셀) + NormalizedBox (0~1)
│   ├── LayoutBlock.swift               # 레이아웃 블록 모델
│   ├── ClassifiedBlock.swift           # 분류된 블록 모델
│   ├── BlockType.swift                 # BlockType, BlockAction, PositionZone 열거형
│   └── LayoutResult.swift              # layout.json, classification.json 직렬화 모델
│
├── Stage1_Layout/
│   ├── LayoutDetector.swift            # Stage 1 진입점
│   ├── VisionTextDetector.swift        # Vision VNRecognizeTextRequest (.fast) 래퍼
│   ├── BlockClusterer.swift            # 인접 바운딩 박스 클러스터링
│   ├── ColumnDetector.swift            # 1단/2단 조판 감지 (K-means)
│   └── ReadingOrderSorter.swift        # 읽기 순서 결정
│
├── Stage2_Classification/
│   ├── BlockClassifier.swift           # 규칙 체인 실행기
│   ├── ImageCropper.swift              # 이미지 영역 크롭 & PNG 저장
│   └── Rules/
│       ├── ClassificationRule.swift    # Rule 프로토콜 + PageContext
│       ├── HeaderFooterRule.swift      # Header/Footer → skip
│       ├── PageNumberRule.swift        # 페이지 번호 → skip
│       ├── DividerRule.swift           # 구분선 → image 또는 markdown_hr
│       ├── HeadingRule.swift           # 제목 → ocr (level 1~3)
│       ├── FormulaRule.swift           # 수식 → image
│       ├── FigureRule.swift            # 그림 → image
│       └── TableRule.swift             # 표 → ocr 또는 image
│
├── Stage3_OCR/
│   ├── OCRProcessor.swift              # Stage 3 진입점
│   ├── VisionOCREngine.swift           # Vision VNRecognizeTextRequest (.accurate) 래퍼
│   ├── TextPostProcessor.swift         # 줄 병합, 하이픈 처리, 리거처, 인용부호 정리
│   └── MarkdownAssembler.swift         # 최종 Markdown 조립 (표, 각주 포함)
│
└── Utilities/
    ├── PDFRenderer.swift               # PDFKit → CGImage 렌더링
    ├── ImageUtils.swift                # 이미지 크롭/저장
    └── Logger.swift                    # swift-log 로거 + JSON Lines 이벤트
```

## 주요 설계 결정

### 좌표계

두 가지 좌표계를 동시에 사용한다:

| 좌표계 | 원점 | Y축 | 용도 |
|--------|------|-----|------|
| **픽셀 (BoundingBox)** | 좌상단 | 위→아래 | 블록 클러스터링, 이미지 크롭, 읽기 순서 |
| **정규화 (NormalizedBox)** | 좌하단 | 아래→위 | Vision 프레임워크 호환, JSON 출력 |

변환 공식:
```
pixelX = normalizedX × imageWidth
pixelY = (1 - normalizedY - normalizedHeight) × imageHeight
```

### 분류 규칙 체인 (Chain of Responsibility)

`ClassificationRule` 프로토콜을 구현하는 규칙들이 우선순위 순으로 체인을 형성한다. 첫 번째 매칭 규칙이 블록의 타입과 처리 방식을 결정한다.

```
HeaderFooterRule → PageNumberRule → DividerRule → HeadingRule
→ FormulaRule → FigureRule → TableRule → (기본: paragraph)
```

새 규칙을 추가하려면:
1. `ClassificationRule` 프로토콜 구현
2. `BlockClassifier.defaultRules` 배열에 적절한 우선순위 위치에 삽입

### 이미지 폴백 전략

OCR confidence가 임계값(기본 0.6) 미만이거나, 수식/그림/복잡한 표로 분류된 블록은 이미지로 크롭하여 Markdown에 `![alt](images/block_NNN_type.png)` 형태로 삽입한다.

### 파일 기반 IPC

Backend는 처리 결과를 파일로 저장하고, Frontend는 이 파일을 감시(FSEvents)하여 실시간 반영한다. 직접적인 API 호출 없이 파일 시스템만으로 통신한다.

- `status.json`: Frontend가 폴링하여 전체 진행률 표시
- `layout.json`: 페이지별 블록 오버레이 렌더링
- `classification.json`: 블록 타입별 색상 코딩
- `page.md`: Markdown 프리뷰 패널 갱신

## 블록 타입

| 타입 | 설명 | 처리 방식 |
|------|------|----------|
| `heading` | 제목 (level 1~3) | OCR → `# `, `## `, `### ` |
| `paragraph` | 본문 텍스트 | OCR → 일반 텍스트 |
| `list_item` | 목록 항목 | OCR → `- ` |
| `table` | 표 | OCR → Markdown 표 또는 이미지 폴백 |
| `formula` | 수식 | 이미지 크롭 → `![수식](path)` |
| `figure` | 그림/도표 | 이미지 크롭 → `![그림](path)` |
| `caption` | 캡션 텍스트 | OCR → `*이탤릭*` |
| `divider` | 구분선 | `---` 또는 이미지 |
| `header` | 페이지 헤더 (반복 텍스트) | skip |
| `footer` | 페이지 푸터 | skip |
| `page_number` | 페이지 번호 | skip |
| `code` | 코드 블록 | OCR → 코드 블록 |
| `footnote` | 각주 | OCR → `[^n]` + 페이지 끝 각주 |
| `unknown` | 분류 불가 | 이미지 폴백 |

## stdout 이벤트

Backend는 stdout으로 JSON Lines 형식의 이벤트를 출력한다:

```jsonl
{"event":"page_start","page":"1","timestamp":"2026-03-27T10:31:00+09:00"}
{"event":"stage_complete","page":"1","stage":"layout","timestamp":"..."}
{"event":"stage_complete","page":"1","stage":"classification","timestamp":"..."}
{"event":"stage_complete","page":"1","stage":"ocr","timestamp":"..."}
{"event":"page_complete","page":"1","timestamp":"..."}
```

## 의존성

| 패키지 | 용도 |
|--------|------|
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | CLI 인자 파싱 |
| [swift-log](https://github.com/apple/swift-log) | 구조화된 로깅 |
| Vision (시스템) | 텍스트 감지 및 OCR |
| PDFKit (시스템) | PDF 렌더링 |
| CoreGraphics (시스템) | 이미지 처리 |

## 테스트 커버리지

| Suite | 테스트 수 | 검증 대상 |
|-------|----------|----------|
| BoundingBoxTests | 6 | 좌표 변환, 왕복 정밀도, JSON 직렬화 |
| BlockTypeTests | 2 | 열거형 직렬화, rawValue 매핑 |
| JobTests | 4 | 설정 기본값, JSON 왕복 |
| StatusTests | 6 | 상태 머신 전이 (queued→processing→completed/failed) |
| FileOutputManagerTests | 4 | 디렉토리 생성, 파일 I/O |
| BlockClustererTests | 8 | 병합/분리, 위치 영역 판정 |
| ColumnDetectorTests | 4 | 1단/2단 감지, 엣지 케이스 |
| ReadingOrderSorterTests | 4 | 1단/2단 정렬, 전체폭 블록 우선 |
| ClassificationRuleTests | 12 | HeaderFooter, PageNumber, Heading, Divider 규칙 |
| TextPostProcessorTests | 7 | 줄 병합, 하이픈, 리거처, 인용부호 |
| MarkdownAssemblerTests | 11 | 모든 블록 타입 Markdown 출력 |
| CLITests | 4 | 페이지 범위 파싱 |
| MedianTests | 4 | 중앙값 계산 |
| **합계** | **78** | |
