# ScanFlow

스캔된 PDF를 Markdown으로 변환하는 macOS 데스크탑 애플리케이션.

OCR이 불가능한 영역(수식, 그림, 구분선 등)은 이미지로 크롭하여 Markdown에 임베드한다.

## 프로젝트 구조

```
ScanFlow/
├── ScanFlowBackend/       # Swift CLI — PDF → Markdown 변환 엔진
│   ├── Package.swift
│   ├── Sources/
│   └── Tests/
├── PRD.md                 # 제품 요구사항 문서
├── CLAUDE.md              # 코딩 표준 및 개발 규칙
└── plan.md                # 구현 계획 및 체크리스트
```

| 모듈 | 역할 | 기술 |
|------|------|------|
| **ScanFlowBackend** | PDF 파싱, 레이아웃 감지, 영역 분류, OCR, Markdown 생성 | Swift 6, Vision, PDFKit, SPM |
| **ScanFlowApp** (예정) | PDF 뷰어, 레이아웃 오버레이, Markdown 프리뷰 | SwiftUI, macOS 14+ |

두 모듈은 **파일 시스템으로만 통신**한다. Backend가 생성한 JSON/Markdown 파일을 Frontend가 감시(FSEvents)하여 실시간 반영한다.

## 요구사항

- macOS 14.0+
- Xcode 16.0+
- Swift 6.0+

## 빌드 및 실행

### CLI (Backend)

```bash
cd ScanFlowBackend

# 빌드
swift build

# 실행
swift run scanflow-backend <pdf-path> <output-dir> [options]

# 예시
swift run scanflow-backend ~/Documents/textbook.pdf ./output \
    --dpi 300 \
    --languages ko,en \
    --confidence 0.6 \
    --verbose
```

주요 옵션:

| 옵션 | 기본값 | 설명 |
|------|--------|------|
| `--pages` | 전체 | 처리할 페이지 범위 (`"1-10"`, `"5,8,12-15"`) |
| `--dpi` | 300 | PDF 렌더링 해상도 |
| `--languages` | `ko,en` | OCR 언어 (쉼표 구분) |
| `--confidence` | 0.6 | 이미지 폴백 임계값 |
| `--verbose` | false | 상세 로그 출력 |

### 테스트

```bash
cd ScanFlowBackend
swift test
```

## Xcode에서 열기

### Backend (SPM 패키지)

```bash
# 방법 1: Xcode에서 직접 열기
open ScanFlowBackend/Package.swift

# 방법 2: 터미널에서 Xcode 프로젝트 생성 후 열기
cd ScanFlowBackend
swift package generate-xcodeproj   # 선택사항
open Package.swift
```

Xcode가 열리면 자동으로 의존성을 resolve한다. 빌드 타겟으로 `scanflow-backend`를 선택하고 `⌘B`로 빌드, `⌘U`로 테스트를 실행할 수 있다.

> **Scheme 설정 (CLI 실행 시):**
> Product → Scheme → Edit Scheme → Run → Arguments에서
> `$(SRCROOT)/../test.pdf ./output --verbose` 같은 인자를 추가하면
> Xcode 내에서 직접 실행할 수 있다.

### 전체 워크스페이스 (향후)

Frontend(ScanFlowApp)가 추가되면 Xcode Workspace로 통합할 예정:

```bash
open ScanFlow.xcworkspace
```

## 변환 파이프라인

```
PDF ──▶ Stage 1: 레이아웃 감지 ──▶ Stage 2: 영역 분류 ──▶ Stage 3: OCR & Markdown
         │                          │                       │
         ├─ Vision 텍스트 감지       ├─ Header/Footer → skip  ├─ Vision OCR (.accurate)
         ├─ 블록 클러스터링          ├─ Heading → # H1~H3    ├─ 텍스트 후처리
         ├─ 1단/2단 조판 감지        ├─ Formula → 이미지 크롭  ├─ Markdown 조립
         └─ 읽기 순서 결정           ├─ Figure → 이미지 크롭   └─ 전체 문서 병합
                                    └─ Paragraph → OCR
```

### 출력 구조

```
output/{job_id}/
├── job.json              # Job 메타데이터
├── status.json           # 진행 상황 (Frontend 폴링 대상)
├── pages/
│   └── page_001/
│       ├── layout.json         # 블록 바운딩 박스
│       ├── classification.json # 블록 타입 + 처리 방식
│       ├── page.md             # 페이지 Markdown
│       └── images/             # 크롭된 수식/그림
└── result/
    └── full_document.md        # 전체 병합 Markdown
```

## 개발 방법론

- **TDD** (Red-Green-Refactor) — 테스트 먼저 작성
- **Atomic Commits** — 하나의 커밋 = 하나의 논리적 변경
- **Conventional Commits** — `feat:`, `fix:`, `test:`, `refactor:` prefix
- **GitHub Flow** — `main` + 단명 feature 브랜치

자세한 규칙은 [CLAUDE.md](CLAUDE.md) 참조.

## 문서

| 문서 | 내용 |
|------|------|
| [PRD.md](PRD.md) | 제품 요구사항, 데이터 스키마, 알고리즘 상세 |
| [CLAUDE.md](CLAUDE.md) | 코딩 표준, TDD 규칙, Git 워크플로우 |
| [plan.md](plan.md) | 구현 계획, Phase별 체크리스트, 테스트 목록 |
| [ScanFlowBackend/README.md](ScanFlowBackend/README.md) | Backend 아키텍처, API, 테스트 커버리지 상세 |
