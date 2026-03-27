# ScanFlow — Project Plan

> **Version**: 1.0.0
> **Created**: 2026-03-27
> **Methodology**: TDD (Red-Green-Refactor)
> **PRD**: `PRD.md`

---

## Phase 1: 프로젝트 셋업 & SharedModels

### 1.1 SPM 패키지 구조 생성

- [ ] Xcode Workspace 생성 (`ScanFlow.xcworkspace`)
- [ ] `ScanFlowShared` SPM 패키지 생성 (SharedModels)
- [ ] `ScanFlowBackend` SPM 패키지 생성 (CLI Executable)
- [ ] `ScanFlowApp` Xcode 프로젝트 생성 (SwiftUI macOS App)
- [ ] Workspace에 세 프로젝트 통합 및 빌드 확인
- [ ] `swift-argument-parser` 의존성 추가 (Backend)
- [ ] `swift-log` 의존성 추가 (Backend)
- [ ] Swift 6 strict concurrency mode 활성화

### 1.2 SharedModels 패키지 — 데이터 모델

모든 모델은 `Codable`, `Sendable`, `Identifiable` 준수.

#### 1.2.1 BoundingBox & NormalizedBox
- [ ] `BoundingBox` 구조체 (x, y, width, height — 픽셀)
- [ ] `NormalizedBox` 구조체 (x, y, width, height — 0~1 정규화)
- [ ] Vision → Pixel 좌표 변환 함수

**Unit Tests** (`BoundingBoxTests`):
- [ ] `test_normalizedToPixel_standardA4_convertsCorrectly` — A4 300DPI (2480x3508) 변환 검증
- [ ] `test_normalizedToPixel_zeroOrigin_returnsCorrectPixels` — 원점(0,0) 변환
- [ ] `test_normalizedToPixel_fullPage_matchesPageSize` — (0,0,1,1) → 전체 페이지 크기
- [ ] `test_pixelToNormalized_roundTrip_preservesValues` — 변환 왕복 정밀도 검증
- [ ] `test_boundingBox_codable_encodesAndDecodes` — JSON 직렬화/역직렬화
- [ ] `test_normalizedBox_codable_encodesAndDecodes` — JSON 직렬화/역직렬화

#### 1.2.2 BlockType 열거형
- [ ] `BlockType` enum 정의 (heading, paragraph, list_item, table, formula, figure, caption, divider, header, footer, page_number, code, footnote, unknown)

**Unit Tests** (`BlockTypeTests`):
- [ ] `test_blockType_codable_allCasesRoundTrip` — 모든 case JSON 왕복
- [ ] `test_blockType_rawValue_matchesJsonKey` — JSON key와 snake_case 매핑 검증

#### 1.2.3 LayoutBlock
- [ ] `LayoutBlock` 구조체 (id, boundingBox, normalizedBox, detectionConfidence, estimatedFontHeight, textLineCount, positionZone)
- [ ] `PositionZone` enum (header, body, footer, margin)

**Unit Tests** (`LayoutBlockTests`):
- [ ] `test_layoutBlock_codable_roundTrip` — 전체 필드 JSON 왕복
- [ ] `test_layoutBlock_decodingFromLayoutJson_parsesCorrectly` — PRD 예시 layout.json 파싱
- [ ] `test_positionZone_codable_allCasesRoundTrip` — PositionZone 직렬화

#### 1.2.4 ClassifiedBlock
- [ ] `ClassifiedBlock` 구조체 (id, type, headingLevel, action, reason, imagePath, confidence)
- [ ] `BlockAction` enum (ocr, image, skip, markdownHr)

**Unit Tests** (`ClassifiedBlockTests`):
- [ ] `test_classifiedBlock_codable_roundTrip` — 전체 필드 JSON 왕복
- [ ] `test_classifiedBlock_decodingFromClassificationJson_parsesCorrectly` — PRD 예시 파싱
- [ ] `test_classifiedBlock_optionalFields_decodesWithNils` — headingLevel, imagePath nil 처리

#### 1.2.5 JobSettings & JobStatus
- [ ] `JobSettings` 구조체 (dpi, languages, recognitionLevel, imageFormat, confidenceThreshold, excludeHeaderFooter, headerMarginRatio, footerMarginRatio)
- [ ] `Job` 구조체 (jobId, createdAt, pdfPath, totalPages, settings)
- [ ] `JobStatus` 구조체 (state, currentPage, totalPages, currentStep, pagesCompleted, pagesFailed, error, updatedAt)
- [ ] `JobState` enum (queued, processing, completed, failed)
- [ ] `ProcessingStep` enum (layout, classification, ocr, assembly)

**Unit Tests** (`JobTests`):
- [ ] `test_jobSettings_codable_roundTrip` — 설정 JSON 왕복
- [ ] `test_jobSettings_defaults_matchPRDValues` — 기본값 검증 (dpi:300, confidence:0.6 등)
- [ ] `test_jobStatus_codable_roundTrip` — 상태 JSON 왕복
- [ ] `test_jobStatus_decodingFromStatusJson_parsesCorrectly` — PRD 예시 파싱
- [ ] `test_job_codable_roundTrip` — Job 전체 JSON 왕복

#### 1.2.6 PageResult & LayoutResult & ClassificationResult
- [ ] `LayoutResult` 구조체 (pageNumber, pageSize, blocks, readingOrder, detectedColumns, medianFontHeight, processedAt)
- [ ] `ClassificationResult` 구조체 (pageNumber, blocks, processedAt)

**Unit Tests** (`ResultTests`):
- [ ] `test_layoutResult_codable_roundTrip` — layout.json 전체 구조 왕복
- [ ] `test_classificationResult_codable_roundTrip` — classification.json 전체 구조 왕복

### 1.3 Backend CLI 골격

- [ ] `main.swift` — ArgumentParser 기반 CLI 진입점
- [ ] CLI 인자 파싱: `<pdf-path>`, `<output-dir>`, `--pages`, `--config`, `--dpi`, `--languages`, `--confidence`, `--verbose`
- [ ] `Pipeline` 클래스 골격 (빈 3단계 호출)
- [ ] `FileOutputManager` — 작업 디렉토리 생성
- [ ] `Status` — status.json 갱신 로직
- [ ] Logger 설정 (swift-log)

**Unit Tests** (`CLITests`):
- [ ] `test_cliArguments_validInput_parsesCorrectly` — 기본 인자 파싱
- [ ] `test_cliArguments_pageRange_parsesRanges` — "1-10", "5,8,12-15" 파싱
- [ ] `test_cliArguments_defaults_matchPRDValues` — 기본값 검증

**Unit Tests** (`FileOutputManagerTests`):
- [ ] `test_createJobDirectory_validPath_createsStructure` — 디렉토리 구조 생성 검증
- [ ] `test_createJobDirectory_createsPageSubdirectories` — pages/page_001/ 등 생성
- [ ] `test_createJobDirectory_createsResultDirectory` — result/ 디렉토리 생성
- [ ] `test_createJobDirectory_writesJobJson` — job.json 파일 생성 및 내용 검증

**Unit Tests** (`StatusTests`):
- [ ] `test_statusUpdate_initialState_isQueued` — 초기 상태 queued
- [ ] `test_statusUpdate_afterPageStart_isProcessing` — 처리 시작 시 processing
- [ ] `test_statusUpdate_pageComplete_addsToCompleted` — 완료 페이지 추가
- [ ] `test_statusUpdate_allPagesComplete_isCompleted` — 전체 완료 시 completed
- [ ] `test_statusUpdate_error_isFailed` — 에러 발생 시 failed
- [ ] `test_statusUpdate_writesToFile_validJson` — 파일 기록 및 JSON 유효성

---

## Phase 2: Backend — Stage 1: 레이아웃 감지

### 2.1 PDFRenderer

- [ ] `PDFRenderer.render(page:dpi:) -> CGImage` — PDF 페이지를 CGImage로 렌더링

**Unit Tests** (`PDFRendererTests`):
- [ ] `test_render_validPdfPage_returnsCGImage` — 유효한 PDF 페이지 렌더링
- [ ] `test_render_300dpi_returnsCorrectDimensions` — A4 300DPI → 2480x3508 크기 검증
- [ ] `test_render_150dpi_returnsHalfDimensions` — DPI에 따른 크기 변화
- [ ] `test_render_invalidPage_throwsError` — 잘못된 페이지 에러 처리

### 2.2 VisionTextDetector

- [ ] `VisionTextDetector.detect(in:) -> [TextObservation]` — Vision VNRecognizeTextRequest(.fast) 래핑
- [ ] `TextObservation` 구조체 (boundingBox, text, confidence, lineCount)
- [ ] Vision 정규화 좌표 → 픽셀 좌표 변환 적용

**Unit Tests** (`VisionTextDetectorTests`):
- [ ] `test_detect_imageWithText_returnsObservations` — 텍스트 포함 이미지에서 감지
- [ ] `test_detect_blankImage_returnsEmpty` — 빈 이미지에서 빈 결과
- [ ] `test_detect_observations_haveValidBoundingBoxes` — 바운딩 박스 범위 유효성 (0~1)
- [ ] `test_detect_observations_haveNonZeroConfidence` — confidence > 0 검증

### 2.3 BlockClusterer

- [ ] `BlockClusterer.cluster(observations:pageSize:) -> [LayoutBlock]`
- [ ] Y좌표 정렬 → 수직 간격 기반 병합 → 수평 겹침 검사
- [ ] threshold = median(obs heights) × 1.5
- [ ] 병합된 블록의 통합 바운딩 박스 계산
- [ ] estimatedFontHeight, textLineCount 계산
- [ ] positionZone 결정 (header/body/footer/margin)

**Unit Tests** (`BlockClustererTests`):
- [ ] `test_cluster_singleObservation_returnsSingleBlock` — 단일 관측 → 단일 블록
- [ ] `test_cluster_twoCloseObservations_mergesIntoOne` — 인접 관측 → 병합
- [ ] `test_cluster_twoFarObservations_keepsSeparate` — 먼 관측 → 분리 유지
- [ ] `test_cluster_verticallyAligned_mergesCorrectly` — 세로 정렬된 라인 병합
- [ ] `test_cluster_horizontallyNonOverlapping_keepsSeparate` — 수평 비겹침 → 분리
- [ ] `test_cluster_threshold_basedOnMedianHeight` — threshold 계산 검증
- [ ] `test_cluster_mergedBlock_hasCombinedBoundingBox` — 병합 bbox 크기 검증
- [ ] `test_cluster_positionZone_topArea_isHeader` — 상단 8% → header
- [ ] `test_cluster_positionZone_bottomArea_isFooter` — 하단 6% → footer
- [ ] `test_cluster_positionZone_middleArea_isBody` — 중간 → body
- [ ] `test_cluster_estimatedFontHeight_matchesMedianLineHeight` — 폰트 높이 추정

### 2.4 ColumnDetector

- [ ] `ColumnDetector.detect(blocks:pageWidth:) -> ColumnInfo`
- [ ] `ColumnInfo` (columnCount, columnBoundary — 2단일 때 경계 X)
- [ ] K-means (k=1, k=2) 실루엣 비교 로직
- [ ] 2단 판정 조건: gap > pageWidth × 0.25 AND 소수 클러스터 > 20%

**Unit Tests** (`ColumnDetectorTests`):
- [ ] `test_detect_allBlocksCentered_returnsSingleColumn` — 중앙 정렬 → 1단
- [ ] `test_detect_twoDistinctGroups_returnsTwoColumns` — 좌/우 분리 → 2단
- [ ] `test_detect_slightVariation_returnsSingleColumn` — 약간의 변동 → 1단
- [ ] `test_detect_twoColumns_gapExceedsThreshold` — gap > 25% 검증
- [ ] `test_detect_twoColumns_smallMinorCluster_returnsSingleColumn` — 소수 클러스터 < 20% → 1단
- [ ] `test_detect_emptyBlocks_returnsSingleColumn` — 빈 입력 → 기본 1단

### 2.5 ReadingOrderSorter

- [ ] `ReadingOrderSorter.sort(blocks:columnInfo:) -> [String]` — 블록 ID 순서 반환
- [ ] 1단: Y좌표 오름차순
- [ ] 2단: 전체폭 블록(상단) → 좌측 컬럼(Y순) → 우측 컬럼(Y순)

**Unit Tests** (`ReadingOrderSorterTests`):
- [ ] `test_sort_singleColumn_sortsByYAscending` — 1단 Y순 정렬
- [ ] `test_sort_twoColumns_leftThenRight` — 2단 좌→우 정렬
- [ ] `test_sort_twoColumns_fullWidthBlockFirst` — 전체폭 블록 우선
- [ ] `test_sort_sameY_sortsByXAscending` — 같은 Y → X순
- [ ] `test_sort_emptyBlocks_returnsEmpty` — 빈 입력 → 빈 결과

### 2.6 LayoutResult 직렬화 & 저장

- [ ] `LayoutResult` → `layout.json` 파일 저장
- [ ] medianFontHeight 계산 로직

**Unit Tests** (`LayoutResultTests`):
- [ ] `test_layoutResult_toJson_matchesPRDSchema` — PRD 스키마 구조 준수
- [ ] `test_layoutResult_medianFontHeight_calculatedCorrectly` — 중앙값 계산
- [ ] `test_layoutResult_medianFontHeight_oddCount_returnsMiddle` — 홀수 개 중앙값
- [ ] `test_layoutResult_medianFontHeight_evenCount_returnsAverage` — 짝수 개 평균
- [ ] `test_layoutResult_saveToFile_writesValidJson` — 파일 저장 후 재파싱 가능

### 2.7 LayoutDetector 통합

- [ ] `LayoutDetector.detect(image:pageNumber:settings:outputDir:) async throws -> LayoutResult`
- [ ] 파이프라인: VisionTextDetector → BlockClusterer → ColumnDetector → ReadingOrderSorter → 저장

**Unit Tests** (`LayoutDetectorTests`):
- [ ] `test_detect_simpleTextPage_producesValidLayout` — 단순 텍스트 페이지 통합 테스트
- [ ] `test_detect_savesLayoutJson_toCorrectPath` — 올바른 경로에 파일 저장

---

## Phase 3: Backend — Stage 2: 영역 분류

### 3.1 ClassificationRule 프로토콜

- [ ] `ClassificationRule` 프로토콜 정의
  ```swift
  protocol ClassificationRule {
      func classify(block: LayoutBlock, context: PageContext) -> ClassificationResult?
  }
  ```
- [ ] `PageContext` 구조체 (medianFontHeight, pageSize, headerMarginRatio, footerMarginRatio, previousPageTexts)
- [ ] `BlockClassifier` — 규칙 체인 실행 (첫 매칭 승)

**Unit Tests** (`BlockClassifierTests`):
- [ ] `test_classify_appliesRulesInOrder_firstMatchWins` — 우선순위 규칙 적용
- [ ] `test_classify_noRuleMatches_defaultsToParagraph` — 미매칭 → paragraph
- [ ] `test_classify_noRuleMatches_actionIsOcr` — 기본 action은 ocr

### 3.2 HeaderFooterRule

- [ ] Header: normalizedBox.y < headerMarginRatio (기본 0.08)
- [ ] Footer: normalizedBox.maxY > (1 - footerMarginRatio) (기본 0.94)
- [ ] 반복 텍스트 감지 (3페이지 이상 처리 후)
- [ ] action = "skip"

**Unit Tests** (`HeaderFooterRuleTests`):
- [ ] `test_classify_blockInHeaderZone_returnsHeader` — 상단 8% 내 → header
- [ ] `test_classify_blockInFooterZone_returnsFooter` — 하단 6% 내 → footer
- [ ] `test_classify_blockInBodyZone_returnsNil` — body 영역 → nil (미매칭)
- [ ] `test_classify_headerBlock_actionIsSkip` — header action = skip
- [ ] `test_classify_footerBlock_actionIsSkip` — footer action = skip
- [ ] `test_classify_customMarginRatio_respectsConfig` — 커스텀 마진 비율 적용

### 3.3 PageNumberRule

- [ ] position_zone == footer
- [ ] 텍스트가 숫자 1~4자리 (정규식 `^\d{1,4}$`)
- [ ] 라인 1줄, 페이지 하단 중앙/좌/우 끝
- [ ] action = "skip"

**Unit Tests** (`PageNumberRuleTests`):
- [ ] `test_classify_footerSingleDigit_returnsPageNumber` — 하단 "42" → page_number
- [ ] `test_classify_footerFourDigits_returnsPageNumber` — "1234" → page_number
- [ ] `test_classify_footerFiveDigits_returnsNil` — "12345" → nil
- [ ] `test_classify_footerNonNumeric_returnsNil` — "abc" → nil
- [ ] `test_classify_bodyZoneNumber_returnsNil` — body 영역 숫자 → nil
- [ ] `test_classify_pageNumber_actionIsSkip` — action = skip

### 3.4 DividerRule

- [ ] 높이 < medianFontHeight × 0.3
- [ ] 너비 > pageWidth × 0.3
- [ ] 종횡비 (width/height) > 15
- [ ] OR: 텍스트가 반복 문자 ("---", "===", "___", "···")
- [ ] Markdown HR 대체 가능 여부 판단

**Unit Tests** (`DividerRuleTests`):
- [ ] `test_classify_thinWideBlock_returnsDivider` — 얇고 넓은 블록 → divider
- [ ] `test_classify_aspectRatioAbove15_returnsDivider` — 종횡비 > 15
- [ ] `test_classify_repeatedDashes_returnsDivider` — "---" 텍스트
- [ ] `test_classify_repeatedEquals_returnsDivider` — "===" 텍스트
- [ ] `test_classify_normalTextBlock_returnsNil` — 일반 텍스트 → nil
- [ ] `test_classify_tallNarrowBlock_returnsNil` — 높은 블록 → nil
- [ ] `test_classify_divider_actionIsImageOrMarkdownHr` — action 타입 검증

### 3.5 HeadingRule

- [ ] estimatedFontHeight > medianFontHeight × 1.3
- [ ] level 1: > median × 2.0, level 2: > median × 1.5, level 3: > median × 1.3
- [ ] 보조 신호: 1~2줄, 페이지 상단, 이전 블록과 간격 큼
- [ ] action = "ocr"

**Unit Tests** (`HeadingRuleTests`):
- [ ] `test_classify_fontHeight2xMedian_returnsHeadingLevel1` — 2배 → H1
- [ ] `test_classify_fontHeight1_6xMedian_returnsHeadingLevel2` — 1.6배 → H2
- [ ] `test_classify_fontHeight1_4xMedian_returnsHeadingLevel3` — 1.4배 → H3
- [ ] `test_classify_fontHeightEqualMedian_returnsNil` — 동일 크기 → nil
- [ ] `test_classify_fontHeight1_2xMedian_returnsNil` — 1.2배 (임계값 미만) → nil
- [ ] `test_classify_heading_actionIsOcr` — action = ocr
- [ ] `test_classify_headingLevel_isCorrectlySet` — headingLevel 필드 검증

### 3.6 FormulaRule

- [ ] OCR confidence < confidenceThreshold (기본 0.6)
- [ ] 특수문자 비율 > 30%
- [ ] OR: 줄 높이 불균일
- [ ] action = "image", 패딩 10px

**Unit Tests** (`FormulaRuleTests`):
- [ ] `test_classify_lowConfidence_returnsFormula` — confidence 0.3 → formula
- [ ] `test_classify_highSpecialCharRatio_returnsFormula` — 특수문자 40% → formula
- [ ] `test_classify_normalText_returnsNil` — 일반 텍스트 → nil
- [ ] `test_classify_highConfidenceNormalText_returnsNil` — 높은 confidence → nil
- [ ] `test_classify_formula_actionIsImage` — action = image
- [ ] `test_classify_specialCharDetection_recognizesMathSymbols` — ∫, Σ, √ 등 인식

### 3.7 FigureRule

- [ ] 텍스트 커버리지 < 10%
- [ ] 블록 면적 > 페이지 면적의 5%
- [ ] 하단 인접 블록 caption 후보 태깅

**Unit Tests** (`FigureRuleTests`):
- [ ] `test_classify_lowTextCoverage_returnsFigure` — 텍스트 < 10% → figure
- [ ] `test_classify_largeArea_returnsFigure` — 면적 > 5% + 낮은 텍스트
- [ ] `test_classify_smallArea_returnsNil` — 면적 < 5% → nil
- [ ] `test_classify_highTextCoverage_returnsNil` — 텍스트 많음 → nil
- [ ] `test_classify_figure_actionIsImage` — action = image

### 3.8 TableRule

- [ ] 텍스트 블록 격자 패턴 (X 클러스터 3+ AND Y 클러스터 3+)
- [ ] 간단한 표: action = "ocr", type = "table"
- [ ] 복잡한 표 (병합 셀 등): action = "image"

**Unit Tests** (`TableRuleTests`):
- [ ] `test_classify_gridPattern_returnsTable` — 격자 패턴 → table
- [ ] `test_classify_simpleTable_actionIsOcr` — 단순 표 → ocr
- [ ] `test_classify_complexTable_actionIsImage` — 복잡 표 → image
- [ ] `test_classify_nonGridPattern_returnsNil` — 비격자 → nil

### 3.9 ImageCropper

- [ ] `ImageCropper.crop(image:boundingBox:padding:) -> (CGImage, String)`
- [ ] bbox를 padding(10px)만큼 확장 (페이지 경계 클리핑)
- [ ] 배경 여백 트리밍
- [ ] PNG 저장, 상대 경로 반환

**Unit Tests** (`ImageCropperTests`):
- [ ] `test_crop_validRegion_returnsCroppedImage` — 유효 영역 크롭
- [ ] `test_crop_withPadding_expandsRegion` — 패딩 적용 검증
- [ ] `test_crop_nearEdge_clipsToPageBounds` — 경계 근처 클리핑
- [ ] `test_crop_savesAsPng_atCorrectPath` — PNG 저장 경로 검증
- [ ] `test_crop_relativePath_matchesNamingConvention` — block_{id}_{type}.png 네이밍

### 3.10 ClassificationResult 저장

- [ ] `ClassificationResult` → `classification.json` 파일 저장

**Unit Tests** (`ClassificationResultTests`):
- [ ] `test_classificationResult_toJson_matchesPRDSchema` — PRD 스키마 준수
- [ ] `test_classificationResult_saveToFile_writesValidJson` — 파일 저장 및 재파싱

---

## Phase 4: Backend — Stage 3: OCR & Markdown 조립

### 4.1 VisionOCREngine

- [ ] `VisionOCREngine.recognize(image:region:languages:) async throws -> OCRResult`
- [ ] VNRecognizeTextRequest(.accurate) 래핑
- [ ] recognitionLanguages = settings.languages
- [ ] usesLanguageCorrection = true
- [ ] 블록 영역 크롭 후 개별 OCR
- [ ] `OCRResult` (lines: [(text, confidence, boundingBox)])

**Unit Tests** (`VisionOCREngineTests`):
- [ ] `test_recognize_imageWithText_returnsText` — 텍스트 이미지 OCR
- [ ] `test_recognize_koreanText_returnsKorean` — 한국어 텍스트 인식
- [ ] `test_recognize_englishText_returnsEnglish` — 영어 텍스트 인식
- [ ] `test_recognize_blankImage_returnsEmpty` — 빈 이미지 → 빈 결과
- [ ] `test_recognize_linesHaveConfidence_aboveZero` — confidence > 0

### 4.2 TextPostProcessor

- [ ] `TextPostProcessor.process(lines:language:) -> String`
- [ ] 줄 병합: 같은 블록 내 연속 줄 → 공백 연결
- [ ] 하이픈 줄바꿈: "micro-\n" + "scope" → "microscope" (영어만)
- [ ] 한국어: 하이픈 처리 없이 직접 연결
- [ ] 리거처 정규화 (fi, fl)
- [ ] 인용부호 통일 (" " → ", ' ' → ')
- [ ] 불필요한 공백 정리

**Unit Tests** (`TextPostProcessorTests`):
- [ ] `test_process_multipleLines_joinsWithSpace` — 줄 병합
- [ ] `test_process_hyphenatedEnglish_mergesWord` — "micro-\nscope" → "microscope"
- [ ] `test_process_hyphenatedKorean_doesNotMerge` — 한국어 하이픈 유지
- [ ] `test_process_ligatures_normalized` — "ﬁ" → "fi", "ﬂ" → "fl"
- [ ] `test_process_smartQuotes_unified` — 스마트 인용부호 → 일반 인용부호
- [ ] `test_process_extraSpaces_trimmed` — "hello   world" → "hello world"
- [ ] `test_process_trailingSpaces_removed` — trailing space 제거
- [ ] `test_process_paragraphBreak_doubleNewline` — 넓은 줄 간격 → \n\n

### 4.3 MarkdownAssembler

- [ ] `MarkdownAssembler.assemble(classification:ocrResults:readingOrder:) -> String`
- [ ] reading_order 순서대로 블록 처리
- [ ] heading → `# `, `## `, `### ` + OCR 텍스트
- [ ] paragraph → OCR 텍스트 + `\n\n`
- [ ] list_item → `- ` + OCR 텍스트
- [ ] formula → `![수식](images/...)`
- [ ] figure → `![그림](images/...)` + caption
- [ ] divider → `---`
- [ ] caption → `*텍스트*`
- [ ] footnote → `[^n]` + 페이지 끝 각주 블록
- [ ] skip (header/footer/page_number) → 무시
- [ ] unknown → `![영역](images/...)`
- [ ] table (ocr) → Markdown 표 변환

**Unit Tests** (`MarkdownAssemblerTests`):
- [ ] `test_assemble_heading1_producesH1Markdown` — heading level 1 → `# text`
- [ ] `test_assemble_heading2_producesH2Markdown` — heading level 2 → `## text`
- [ ] `test_assemble_heading3_producesH3Markdown` — heading level 3 → `### text`
- [ ] `test_assemble_paragraph_producesText` — paragraph → 텍스트 + 빈 줄
- [ ] `test_assemble_listItem_producesBullet` — list_item → `- text`
- [ ] `test_assemble_formula_producesImageLink` — formula → `![수식](path)`
- [ ] `test_assemble_figure_producesImageLink` — figure → `![그림](path)`
- [ ] `test_assemble_figureWithCaption_includesItalicCaption` — caption → `*text*`
- [ ] `test_assemble_divider_producesHorizontalRule` — divider → `---`
- [ ] `test_assemble_skipBlocks_excluded` — header/footer/page_number 제외
- [ ] `test_assemble_unknown_producesImageFallback` — unknown → `![영역](path)`
- [ ] `test_assemble_footnotes_appendedAtEnd` — 각주 페이지 끝 추가
- [ ] `test_assemble_readingOrder_respectsBlockOrder` — 순서 준수
- [ ] `test_assemble_mixedBlocks_producesCorrectMarkdown` — 혼합 블록 통합

### 4.4 표 변환 (buildMarkdownTable)

- [ ] 표 영역 내 OCR 텍스트 → X/Y 클러스터링 → 셀 매핑
- [ ] 첫 행 = 헤더, `|---|` 구분

**Unit Tests** (`MarkdownTableTests`):
- [ ] `test_buildTable_3x3Grid_producesMarkdownTable` — 3열 3행 표
- [ ] `test_buildTable_firstRow_isHeader` — 첫 행 헤더 처리
- [ ] `test_buildTable_hasSeparatorRow` — `|---|---|` 구분 행 존재
- [ ] `test_buildTable_alignsCellsCorrectly` — 셀 내용 올바른 위치

### 4.5 OCRProcessor 통합 & page.md 저장

- [ ] `OCRProcessor.process(image:classification:settings:outputDir:) async throws -> String`
- [ ] 파이프라인: 분류된 블록 → OCR → 후처리 → Markdown 조립 → 저장

**Unit Tests** (`OCRProcessorTests`):
- [ ] `test_process_savesPageMd_toCorrectPath` — pages/page_NNN/page.md 저장
- [ ] `test_process_pageMarkdown_isNonEmpty` — 결과 비어있지 않음

### 4.6 전체 문서 병합

- [ ] 모든 page.md → result/full_document.md 병합
- [ ] 이미지 상대 경로 보정 (pages/page_001/images/... → images/...)
- [ ] result/images/ 복사

**Unit Tests** (`DocumentMergerTests`):
- [ ] `test_merge_multiplePages_concatenatesInOrder` — 페이지 순서 병합
- [ ] `test_merge_imagePathsRewritten_toRelative` — 이미지 경로 보정
- [ ] `test_merge_pagesSeparatedByNewlines` — 페이지 간 구분

---

## Phase 5: Backend — Pipeline 통합

### 5.1 Pipeline 오케스트레이터

- [ ] `Pipeline.run(pdfPath:outputDir:settings:pages:) async throws`
- [ ] 페이지 단위 순차 처리: Stage1 → Stage2 → Stage3
- [ ] 각 단계 완료 시 status.json 갱신
- [ ] stdout JSON Lines 이벤트 출력
- [ ] 에러 발생 시 해당 페이지 실패 기록, 다음 페이지 계속

**Unit Tests** (`PipelineTests`):
- [ ] `test_run_singlePage_completesAllStages` — 단일 페이지 전체 파이프라인
- [ ] `test_run_updatesStatusJson_perStage` — 단계별 status.json 갱신 확인
- [ ] `test_run_pageRange_processesOnlySpecifiedPages` — 페이지 범위 필터링
- [ ] `test_run_pageError_continuesNextPage` — 에러 시 계속 진행
- [ ] `test_run_pageError_recordsInPagesFailed` — 실패 페이지 기록
- [ ] `test_run_allComplete_statusIsCompleted` — 전체 완료 상태
- [ ] `test_run_outputsJsonLinesEvents` — stdout 이벤트 출력

---

## Phase 6: Frontend — PDF 뷰 & 기본 UI

### 6.1 앱 골격 & 메인 레이아웃

- [ ] `ScanFlowApp.swift` — @main 진입점
- [ ] `ContentView.swift` — NavigationSplitView (3패널)
- [ ] `AppState` — 앱 전체 상태 (@Observable)
- [ ] `SplitContentView` — 좌우 분할 뷰

> Note: SwiftUI View 테스트는 ViewInspector 등이 필요하므로 수동 검증 위주.
> 상태 로직은 unit test 가능.

**Unit Tests** (`AppStateTests`):
- [ ] `test_appState_initialState_noDocumentLoaded` — 초기 상태 검증
- [ ] `test_appState_loadPdf_updatesCurrentDocument` — PDF 로딩 상태

### 6.2 PDF 파일 열기 & 페이지 렌더링

- [ ] PDF 파일 선택 (NSOpenPanel)
- [ ] `PDFDocumentLoader` — PDFKit 문서 로딩
- [ ] `PDFPageView` — 단일 페이지 렌더링
- [ ] `PageThumbnailList` — 사이드바 썸네일

**Unit Tests** (`PDFDocumentLoaderTests`):
- [ ] `test_load_validPdf_returnsDocument` — 유효 PDF 로딩
- [ ] `test_load_invalidFile_throwsError` — 잘못된 파일 에러
- [ ] `test_load_pageCount_matchesExpected` — 페이지 수 검증

### 6.3 BackendProcessManager

- [ ] `Process` spawn/kill/monitor
- [ ] `@Published isRunning`, `exitCode`
- [ ] Backend 실행 파일 경로 결정 (개발/배포)

**Unit Tests** (`BackendProcessManagerTests`):
- [ ] `test_start_setsIsRunningTrue` — 시작 시 isRunning = true
- [ ] `test_stop_setsIsRunningFalse` — 중단 시 isRunning = false
- [ ] `test_processComplete_setsExitCode` — 완료 시 exitCode 설정

### 6.4 FileWatcher

- [ ] FSEvents 기반 디렉토리 감시
- [ ] `FileEvent` 발행 (statusUpdated, layoutReady, classificationReady, markdownReady)
- [ ] `OutputDirectoryReader` — 작업 디렉토리 파싱

**Unit Tests** (`OutputDirectoryReaderTests`):
- [ ] `test_readStatus_validJson_returnsJobStatus` — status.json 파싱
- [ ] `test_readLayout_validJson_returnsLayoutResult` — layout.json 파싱
- [ ] `test_readClassification_validJson_returnsClassificationResult` — classification.json 파싱
- [ ] `test_readMarkdown_validFile_returnsString` — page.md 읽기
- [ ] `test_readStatus_missingFile_returnsNil` — 파일 없음 → nil

### 6.5 LayoutOverlayView

- [ ] 블록별 반투명 사각형 오버레이
- [ ] normalizedBox → view 좌표 변환
- [ ] BlockType별 색상 매핑

**Unit Tests** (`BlockTypeColorMapTests`):
- [ ] `test_color_heading_isBlue` — heading → #4A90D9
- [ ] `test_color_paragraph_isGreen` — paragraph → #7BC67E
- [ ] `test_color_formula_isRed` — formula → #E74C3C
- [ ] `test_color_allBlockTypes_haveAssignedColors` — 모든 타입에 색상 존재

---

## Phase 7: Frontend — Markdown 프리뷰 & 통합

### 7.1 MarkdownPreviewView

- [ ] Markdown 렌더링 (AttributedString)
- [ ] 로컬 이미지 인라인 표시 (`![alt](path)` 파싱)
- [ ] basePath 기준 상대 경로 해석

### 7.2 MarkdownSourceView

- [ ] 원본 Markdown 텍스트 뷰 (편집 가능)
- [ ] 프리뷰 ↔ 소스 토글

### 7.3 ProcessingToolbar

- [ ] 변환 시작/중지/재시도 버튼
- [ ] `ProgressIndicator` — 진행률 표시
- [ ] `SettingsPanel` — DPI, 언어, 임계값 설정

**Unit Tests** (`SettingsPanelTests` — ViewModel):
- [ ] `test_settings_defaults_matchJobSettingsDefaults` — 기본값 일치
- [ ] `test_settings_updateDpi_reflectsInJobSettings` — DPI 변경 반영

### 7.4 통합 연동

- [ ] FileWatcher → AppState → Views 연결
- [ ] Backend 시작 → status.json 폴링 → 진행률 갱신
- [ ] layout.json 감지 → 오버레이 표시
- [ ] classification.json 감지 → 색상 업데이트
- [ ] page.md 감지 → Markdown 패널 갱신

---

## Phase 8: 품질 개선 & 최적화

### 8.1 정확도 개선

- [ ] Header/Footer 반복 텍스트 DB (3페이지 이상 비교)
- [ ] 2단 조판 테스트 & 튜닝 (영문 논문 등)
- [ ] 한국어 OCR 정확도 검증 (다양한 폰트, 글씨 크기)

**Unit Tests** (`RepeatedTextDetectorTests`):
- [ ] `test_detect_sameTextOnThreePages_marksAsRepeated` — 3페이지 반복 텍스트 감지
- [ ] `test_detect_uniqueText_notMarkedAsRepeated` — 고유 텍스트 미감지
- [ ] `test_detect_similarButNotIdentical_notMarkedAsRepeated` — 유사 텍스트 구분

### 8.2 성능 최적화

- [ ] 대용량 PDF 메모리 프로파일링
- [ ] 페이지 단위 autorelease pool 적용
- [ ] 불필요한 이미지 메모리 해제

### 8.3 에러 핸들링 강화

- [ ] 개별 페이지 실패 시 복구/재시도 로직
- [ ] 사용자 친화적 에러 메시지
- [ ] 부분 결과 저장 (실패 페이지 제외하고 병합)

### 8.4 통합 테스트

- [ ] 한국어 소설 PDF — 단순 1단, 텍스트 위주
- [ ] 한국어 교재 PDF — 제목/본문/수식/표 혼합
- [ ] 영문 논문 (2단) — 2단 조판, 수식, 참고문헌
- [ ] 스캔 품질 낮은 PDF — 기울어짐, 노이즈
- [ ] 표가 많은 보고서 — 복잡한 표, 병합 셀
- [ ] 전체 파이프라인 end-to-end 실행 검증

---

## Test Summary

| Phase | Test File | Test Count (approx) |
|-------|-----------|---------------------|
| 1 | BoundingBoxTests | 6 |
| 1 | BlockTypeTests | 2 |
| 1 | LayoutBlockTests | 3 |
| 1 | ClassifiedBlockTests | 3 |
| 1 | JobTests | 5 |
| 1 | ResultTests | 2 |
| 1 | CLITests | 3 |
| 1 | FileOutputManagerTests | 4 |
| 1 | StatusTests | 6 |
| 2 | PDFRendererTests | 4 |
| 2 | VisionTextDetectorTests | 4 |
| 2 | BlockClustererTests | 11 |
| 2 | ColumnDetectorTests | 6 |
| 2 | ReadingOrderSorterTests | 5 |
| 2 | LayoutResultTests | 5 |
| 2 | LayoutDetectorTests | 2 |
| 3 | BlockClassifierTests | 3 |
| 3 | HeaderFooterRuleTests | 6 |
| 3 | PageNumberRuleTests | 6 |
| 3 | DividerRuleTests | 7 |
| 3 | HeadingRuleTests | 7 |
| 3 | FormulaRuleTests | 6 |
| 3 | FigureRuleTests | 5 |
| 3 | TableRuleTests | 4 |
| 3 | ImageCropperTests | 5 |
| 3 | ClassificationResultTests | 2 |
| 4 | VisionOCREngineTests | 5 |
| 4 | TextPostProcessorTests | 8 |
| 4 | MarkdownAssemblerTests | 14 |
| 4 | MarkdownTableTests | 4 |
| 4 | OCRProcessorTests | 2 |
| 4 | DocumentMergerTests | 3 |
| 5 | PipelineTests | 7 |
| 6 | AppStateTests | 2 |
| 6 | PDFDocumentLoaderTests | 3 |
| 6 | BackendProcessManagerTests | 3 |
| 6 | OutputDirectoryReaderTests | 5 |
| 6 | BlockTypeColorMapTests | 4 |
| 7 | SettingsPanelTests | 2 |
| 8 | RepeatedTextDetectorTests | 3 |
| **Total** | | **~190** |

---

## Execution Notes

- **TDD 순서**: 각 체크리스트 항목에서 Unit Test를 먼저 작성(Red), 구현(Green), 리팩토링(Refactor)
- **Phase 순서**: Phase 1 → 2 → 3~4 병렬 가능 → 5 → 6 → 7 → 8
- **Phase 3(Frontend PDF뷰)과 Phase 3(Backend 분류)는 독립적이므로 병렬 진행 가능**
- **각 Phase 완료 시 코드 리뷰 수행**
- **Vision/PDFKit 의존 테스트는 실제 이미지 fixture 필요** — `Tests/Fixtures/` 디렉토리에 관리
