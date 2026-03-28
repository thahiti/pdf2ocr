# ScanFlow

스캔된 PDF를 Markdown으로 변환하는 macOS 데스크탑 애플리케이션.

Vision 프레임워크로 페이지 레이아웃을 감지하고, 블록별로 OCR을 수행하며, OCR이 불가능한 영역(수식, 그림, 구분선 등)은 이미지로 크롭하여 Markdown에 임베드한다.

## 1. 프로젝트 개요

### 아키텍처

ScanFlow는 Backend(변환 엔진)와 Frontend(UI)를 완전히 분리하며, 두 모듈은 파일 시스템으로만 통신한다.

```
┌─────────────────────────────────────────────────────────┐
│                     macOS App                            │
│                                                         │
│  ┌──────────────────┐         ┌───────────────────────┐ │
│  │  Frontend         │  파일   │  Backend (CLI)         │ │
│  │  (SwiftUI)        │ ◀────▶ │  (Swift Executable)    │ │
│  │  PDF뷰 + MD프리뷰  │  시스템  │  PDF→Layout→OCR→MD    │ │
│  └──────────────────┘         └───────────────────────┘ │
│            │                            │               │
│            └────────────┬───────────────┘               │
│                         ▼                               │
│               작업 디렉토리 /output/{job_id}/             │
└─────────────────────────────────────────────────────────┘
```

### 변환 파이프라인

Backend는 3단계 파이프라인으로 PDF를 처리한다:

| 단계 | 이름 | 입력 | 출력 | 핵심 기술 |
|------|------|------|------|----------|
| Stage 1 | 레이아웃 감지 | PDF 페이지 이미지 | `layout.json` | Vision (.fast), K-means 컬럼 감지 |
| Stage 2 | 영역 분류 | `layout.json` + 이미지 | `classification.json` + 크롭 이미지 | 규칙 체인 (7개 분류 규칙) |
| Stage 3 | OCR & Markdown | `classification.json` + 이미지 | `page.md` | Vision (.accurate), 텍스트 후처리 |

```
PDF ──▶ Stage 1: 레이아웃 감지 ──▶ Stage 2: 영역 분류 ──▶ Stage 3: OCR & Markdown
         │                          │                       │
         ├─ Vision 텍스트 감지       ├─ Header/Footer → skip  ├─ Vision OCR (.accurate)
         ├─ 블록 클러스터링          ├─ Heading → # H1~H3    ├─ 텍스트 후처리
         ├─ 1단/2단 조판 감지        ├─ Formula → 이미지 크롭  ├─ Markdown 조립
         └─ 읽기 순서 결정           ├─ Figure → 이미지 크롭   └─ 전체 문서 병합
                                    └─ Paragraph → OCR
```

### 프로젝트 구조

```
ScanFlow/
├── ScanFlowBackend/                # Swift CLI — PDF → Markdown 변환 엔진
│   ├── Package.swift               # SPM 패키지 정의
│   ├── Sources/ScanFlowBackend/
│   │   ├── main.swift              # CLI 진입점 (ArgumentParser)
│   │   ├── Core/                   # Pipeline, Job, Status, FileOutputManager
│   │   ├── Models/                 # BoundingBox, LayoutBlock, ClassifiedBlock, BlockType
│   │   ├── Stage1_Layout/          # VisionTextDetector, BlockClusterer, ColumnDetector
│   │   ├── Stage2_Classification/  # BlockClassifier, 7 Rules, ImageCropper
│   │   ├── Stage3_OCR/             # VisionOCREngine, TextPostProcessor, MarkdownAssembler
│   │   └── Utilities/              # PDFRenderer, ImageUtils, Logger
│   └── Tests/ScanFlowBackendTests/ # 78개 유닛 테스트
│
├── PRD.md                          # 제품 요구사항 문서
├── CLAUDE.md                       # 코딩 표준 및 개발 규칙
└── plan.md                         # 구현 계획 및 체크리스트
```

| 모듈 | 상태 | 역할 | 기술 |
|------|------|------|------|
| **ScanFlowBackend** | 구현 완료 | PDF 파싱, 레이아웃 감지, 영역 분류, OCR, Markdown 생성 | Swift 6, Vision, PDFKit, SPM |
| **ScanFlowApp** | 예정 | PDF 뷰어, 레이아웃 오버레이, Markdown 프리뷰 | SwiftUI, macOS 14+ |

### 출력 디렉토리

변환 실행 시 아래 구조의 작업 디렉토리가 생성된다:

```
output/{job_id}/
├── job.json                    # Job 메타데이터 (설정, 페이지 수 등)
├── status.json                 # 처리 진행 상황 (Frontend 폴링 대상)
├── pages/
│   └── page_001/
│       ├── layout.json         # 블록 바운딩 박스 + 읽기 순서
│       ├── classification.json # 블록 타입 + 처리 방식 (ocr/image/skip)
│       ├── page.md             # 페이지별 Markdown
│       └── images/             # 크롭된 수식/그림/구분선
│           ├── block_003_figure.png
│           └── block_007_formula.png
└── result/
    └── full_document.md        # 전체 페이지 병합 Markdown
```

## 2. 프로젝트 열기

### 요구사항

- macOS 14.0 이상
- Xcode 16.0 이상 (Swift 6.0 포함)

### Xcode에서 열기

```bash
# Backend SPM 패키지를 Xcode에서 열기
open ScanFlowBackend/Package.swift
```

Xcode가 열리면 자동으로 의존성(`swift-argument-parser`, `swift-log`)을 resolve한다.

**Scheme 설정 (Xcode에서 CLI 실행):**

1. 빌드 타겟으로 `scanflow-backend` 선택
2. Product → Scheme → Edit Scheme → Run → Arguments
3. "Arguments Passed On Launch"에 추가:
   ```
   /path/to/input.pdf
   /path/to/output
   --verbose
   ```
4. `⌘R`로 실행

### 터미널에서 열기

```bash
# 프로젝트 디렉토리로 이동
cd ScanFlowBackend

# 의존성 resolve (선택사항 — 빌드 시 자동 실행됨)
swift package resolve
```

## 3. 빌드, 테스트, 실행

모든 명령은 `ScanFlowBackend/` 디렉토리에서 실행한다.

```bash
cd ScanFlowBackend
```

### 빌드

```bash
# Debug 빌드
swift build

# Release 빌드 (최적화)
swift build -c release
```

### 테스트

```bash
# 전체 테스트 실행 (78개 테스트, 17개 suite)
swift test

# 상세 출력
swift test --verbose

# 특정 테스트만 실행
swift test --filter BlockClustererTests
swift test --filter MarkdownAssemblerTests
```

테스트 커버리지:

| Suite | 테스트 수 | 검증 대상 |
|-------|----------|----------|
| BoundingBoxTests | 6 | 좌표 변환, JSON 직렬화 |
| BlockTypeTests | 2 | 열거형 직렬화 |
| JobTests | 4 | 설정 기본값, JSON 왕복 |
| StatusTests | 6 | 상태 머신 전이 |
| FileOutputManagerTests | 4 | 디렉토리 생성, 파일 I/O |
| BlockClustererTests | 8 | 블록 병합/분리, 영역 판정 |
| ColumnDetectorTests | 4 | 1단/2단 감지 |
| ReadingOrderSorterTests | 4 | 읽기 순서 정렬 |
| ClassificationRuleTests | 12 | 7개 분류 규칙 |
| TextPostProcessorTests | 7 | 줄 병합, 하이픈, 리거처 |
| MarkdownAssemblerTests | 11 | 모든 블록 타입 Markdown 출력 |
| CLITests | 4 | 페이지 범위 파싱 |
| MedianTests | 4 | 중앙값 계산 |

### 실행

```bash
# 기본 실행
swift run scanflow-backend <pdf-path> <output-dir>

# 전체 옵션
swift run scanflow-backend <pdf-path> <output-dir> \
    --pages "1-10" \
    --dpi 300 \
    --languages ko,en \
    --confidence 0.6 \
    --verbose

# 예시: 교재 PDF 1~5페이지만 변환
swift run scanflow-backend ~/Documents/textbook.pdf ./output \
    --pages "1-5" \
    --verbose
```

CLI 옵션:

| 옵션 | 기본값 | 설명 |
|------|--------|------|
| `<pdf-path>` | (필수) | 입력 PDF 파일 경로 |
| `<output-dir>` | (필수) | 출력 디렉토리 경로 |
| `--pages` | 전체 페이지 | 처리할 페이지 범위 (`"1-10"`, `"5,8,12-15"`) |
| `--dpi` | `300` | PDF 렌더링 해상도 |
| `--languages` | `ko,en` | OCR 언어 (쉼표 구분) |
| `--confidence` | `0.6` | 이미지 폴백 임계값 (미만 시 이미지로 대체) |
| `--config` | - | 설정 JSON 파일 경로 (JobSettings 형식) |
| `--verbose` | `false` | 상세 로그 출력 |

종료 코드:

| 코드 | 의미 |
|------|------|
| 0 | 성공 (모든 페이지 처리 완료) |
| 1 | 부분 실패 (일부 페이지 실패, 나머지 성공) |
| 2 | 치명적 오류 (PDF 로드 실패 등) |

## 문서

| 문서 | 내용 |
|------|------|
| [PRD.md](PRD.md) | 제품 요구사항, JSON 스키마, 알고리즘 상세, UI 레이아웃 |
| [CLAUDE.md](CLAUDE.md) | 코딩 표준, TDD 규칙, Swift 6 규칙, Git 워크플로우 |
| [plan.md](plan.md) | 8개 Phase 구현 계획, ~190개 테스트 체크리스트 |
| [ScanFlowBackend/README.md](ScanFlowBackend/README.md) | Backend 아키텍처 상세, 설계 결정, API 문서 |
