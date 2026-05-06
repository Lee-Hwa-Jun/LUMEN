![샘플 이미지](https://github.com/Lee-Hwa-Jun/LUMEN/blob/main/screenshot/IMG_0699.PNG)
![샘플 이미지](https://github.com/Lee-Hwa-Jun/LUMEN/blob/main/screenshot/IMG_0700.PNG)
![샘플 이미지](https://github.com/Lee-Hwa-Jun/LUMEN/blob/main/screenshot/IMG_0701.PNG)
![샘플 이미지](https://github.com/Lee-Hwa-Jun/LUMEN/blob/main/screenshot/IMG_0702.PNG)
![샘플 이미지](https://github.com/Lee-Hwa-Jun/LUMEN/blob/main/screenshot/IMG_0703.PNG)


# LUMEN

LUMEN is a native SwiftUI iOS app for sleep-pattern awareness, REM cue scheduling, and local dream journaling. It reads the user's own HealthKit sleep analysis data, estimates likely REM cue windows from historical patterns, and helps track recurring dream signs.

LUMEN is a wellness and journaling app. It is not a medical device and does not diagnose, treat, or monitor sleep disorders in real time.

## Features

### Sleep Analysis

- Reads HealthKit `sleepAnalysis` samples with read-only permission.
- Loads recent sleep data from the user's iPhone.
- Groups sleep samples by date.
- Shows sleep-stage intervals in a daily graph.
- Summarizes analyzed nights, weekday-specific patterns, first REM offset, REM cycle estimate, and predicted REM cue count.

### REM Cue Scheduling

- Predicts REM cue times from a target sleep start time.
- Schedules local notifications for predicted REM cue windows.
- Cancels existing pending REM cue notifications before scheduling new ones.
- Supports custom sound names with a safe default-sound fallback when sound files are missing.
- Uses local notifications only. Push Notifications are not used.

### Wake Alarm MVP

- Lets the user choose a wake window, such as 06:30-07:30.
- Scores candidate wake times using predicted REM cue proximity and a conservative late-window preference.
- Shows a visual score chart explaining why a recommended wake time was selected.
- Schedules the selected wake time using local notifications.
- Clearly presents the alarm as prediction-based, not real-time sleep-stage detection.

### Dream Journal

- Stores dream entries locally with SwiftData.
- Supports title, body, dream date, lucid dream flag, and lucidity score.
- Keeps dream content on device. No server sync or external upload is used.

### Dream Sign Extraction

- Extracts recurring dream-sign candidates after at least two dream entries exist.
- Uses a simple Korean/English tokenizer and basic stopword filtering.
- Scores candidates by occurrence count and entry coverage.
- Supports manual dream-sign creation, hiding, and deletion.

### Home Dashboard

- Shows a quick overview of tonight's predicted sleep pattern.
- Displays pending REM cue notification count and wake alarm status.
- Surfaces top dream signs.
- Provides shortcuts to the dream journal and dream signs tabs.

### Localization

- Uses `Localizable.xcstrings`.
- Includes Korean and English strings.
- Avoids medical-effect claims in user-visible copy.

## Privacy

LUMEN is local-first.

- HealthKit data is read from the user's device.
- Dream journal and dream sign data are stored locally with SwiftData.
- Dream content is not sent to a server.
- iCloud sync, server sync, ResearchKit, and Push Notifications are not part of this MVP.

HealthKit permissions are intentionally minimal:

- Read: `sleepAnalysis`
- Write: none

## Requirements

- Xcode
- iOS Simulator or real iPhone
- HealthKit-enabled real iPhone for meaningful sleep data testing

HealthKit sleep data cannot be fully validated on a simulator. Use a real iPhone with Health enabled and existing sleep data for end-to-end testing.

## Project Structure

```text
LUMEN/
  Features/
    DreamJournal/
    DreamSigns/
    Home/
    RemCue/
    Settings/
    SleepAnalysis/
    WakeAlarm/
  Localization/
  Models/
  Services/
LUMENTests/
build.sh
test.sh
```

## Build

```bash
./build.sh
```

The build script uses the `LUMEN` scheme and selects an available iOS Simulator destination.

## Test

```bash
./test.sh
```

The test script runs the `LUMENTests` suite. Current core logic coverage includes:

- `SleepPatternAnalyzer`
- `DreamSignExtractor`
- `WakeAlarmScorer`
- Notification scheduling date generation
- SwiftData model creation
- Protocol-based HealthKit and notification mockability

## Manual Device Setup

To test the HealthKit flow on an iPhone:

1. Build and run LUMEN on a real iPhone.
2. Open the Sleep Analysis tab.
3. Tap the HealthKit permission request button.
4. In Health permissions, allow LUMEN to read sleep data.
5. Return to the app and load recent sleep samples.

To test notifications:

1. Allow local notification permission when prompted.
2. Schedule REM cue notifications or a wake alarm from the app.
3. Confirm pending notification counts from the Home or REM Cue tab.

## Notes

- REM cue times are predictions from historical sleep patterns, not live REM detection.
- Wake alarm recommendations are predictions, not real-time sleep-stage sensing.
- Custom `.caf` sound filenames are defined in code, but missing files safely fall back to the default notification sound.

---

# LUMEN 한국어 소개

LUMEN은 SwiftUI로 만든 iOS 앱입니다. 사용자의 HealthKit 수면 분석 데이터를 읽어 과거 수면 패턴을 바탕으로 예상 REM 큐 시간을 계산하고, 로컬 꿈일기와 꿈표식 관리를 도와줍니다.

LUMEN은 웰니스와 꿈 기록을 위한 앱입니다. 의료기기가 아니며, 수면 장애를 진단하거나 치료하거나 실시간으로 감지하지 않습니다.

## 주요 기능

### 수면 분석

- HealthKit `sleepAnalysis` 데이터를 읽기 전용 권한으로 불러옵니다.
- 사용자의 iPhone에 저장된 최근 수면 데이터를 조회합니다.
- 수면 샘플을 날짜별로 그룹화합니다.
- 날짜별 수면 단계 구간을 그래프로 보여줍니다.
- 분석된 수면일 수, 요일별 패턴, 첫 REM까지의 예상 시간, REM 주기 추정값, 예상 REM 큐 개수를 요약합니다.

### REM 큐 알림

- 목표 취침 시간을 기준으로 예상 REM 큐 시간을 계산합니다.
- 예상 REM 큐 시간에 로컬 알림을 예약합니다.
- 새 알림을 예약하기 전에 기존 REM 큐 알림을 취소합니다.
- 커스텀 사운드 이름을 지원하며, 실제 사운드 파일이 없으면 기본 알림음으로 안전하게 대체합니다.
- Push Notifications는 사용하지 않고 로컬 알림만 사용합니다.

### 기상 알람 MVP

- 사용자가 기상 가능 시간 범위를 설정할 수 있습니다. 예: 06:30-07:30.
- 예상 REM 큐와의 근접도, 선택 범위 안에서의 보수적인 늦은 시간 선호를 바탕으로 후보 시간을 점수화합니다.
- 추천 기상 시간이 왜 선택됐는지 점수 그래프로 보여줍니다.
- 선택된 시간에 로컬 알림을 예약합니다.
- 실시간 수면 단계 감지가 아니라 예측 기반 알람임을 명확히 안내합니다.

### 꿈일기

- SwiftData로 꿈일기를 로컬 저장합니다.
- 제목, 내용, 날짜, 자각몽 여부, 명료도 점수를 기록할 수 있습니다.
- 꿈 내용은 기기 안에만 저장되며 외부 서버로 전송하지 않습니다.

### 꿈표식 추출

- 꿈일기가 2개 이상 있을 때 반복되는 꿈표식 후보를 추출합니다.
- 간단한 한국어/영어 토크나이저와 기본 stopword 제거를 사용합니다.
- 등장 횟수와 여러 꿈일기에 걸친 반복 여부를 바탕으로 점수를 계산합니다.
- 꿈표식 수동 추가, 숨김, 삭제를 지원합니다.

### 홈 대시보드

- 오늘 밤 예상 수면 패턴을 빠르게 보여줍니다.
- 예약된 REM 큐 알림 수와 기상 알람 상태를 표시합니다.
- 주요 꿈표식을 바로 확인할 수 있습니다.
- 꿈일기와 꿈표식 탭으로 바로 이동할 수 있는 버튼을 제공합니다.

### 다국어 지원

- `Localizable.xcstrings` 기반으로 문자열을 관리합니다.
- 한국어와 영어를 지원합니다.
- 사용자에게 보이는 문구에서 의료적 효과를 보장하는 표현을 피합니다.

## 개인정보 보호

LUMEN은 local-first 앱입니다.

- HealthKit 데이터는 사용자의 기기에서 읽습니다.
- 꿈일기와 꿈표식 데이터는 SwiftData로 로컬 저장합니다.
- 꿈 내용은 서버로 전송하지 않습니다.
- MVP 범위에는 iCloud 동기화, 서버 동기화, ResearchKit, Push Notifications가 포함되어 있지 않습니다.

HealthKit 권한은 최소 권한만 요청합니다.

- 읽기: `sleepAnalysis`
- 쓰기: 없음

## 요구 사항

- Xcode
- iOS Simulator 또는 실제 iPhone
- 의미 있는 수면 데이터 테스트를 위한 HealthKit 지원 실제 iPhone

HealthKit 수면 데이터는 시뮬레이터에서 완전히 검증하기 어렵습니다. 실제 iPhone에서 건강 앱이 활성화되어 있고 수면 데이터가 있는 상태로 테스트하는 것을 권장합니다.

## 프로젝트 구조

```text
LUMEN/
  Features/
    DreamJournal/
    DreamSigns/
    Home/
    RemCue/
    Settings/
    SleepAnalysis/
    WakeAlarm/
  Localization/
  Models/
  Services/
LUMENTests/
build.sh
test.sh
```

## 빌드

```bash
./build.sh
```

빌드 스크립트는 `LUMEN` scheme을 사용하고, 사용 가능한 iOS Simulator destination을 선택합니다.

## 테스트

```bash
./test.sh
```

테스트 스크립트는 `LUMENTests` suite를 실행합니다. 현재 주요 로직 테스트 범위는 다음과 같습니다.

- `SleepPatternAnalyzer`
- `DreamSignExtractor`
- `WakeAlarmScorer`
- 알림 예약 날짜 생성 로직
- SwiftData 모델 생성
- HealthKit 및 알림 스케줄러의 protocol 기반 mock 가능성

## 실기기 설정

HealthKit 흐름을 iPhone에서 테스트하려면:

1. 실제 iPhone에서 LUMEN을 빌드하고 실행합니다.
2. 수면 분석 탭을 엽니다.
3. HealthKit 권한 요청 버튼을 누릅니다.
4. 건강 권한 화면에서 LUMEN의 수면 데이터 읽기를 허용합니다.
5. 앱으로 돌아와 최근 수면 데이터를 불러옵니다.

알림을 테스트하려면:

1. 로컬 알림 권한을 허용합니다.
2. 앱에서 REM 큐 알림 또는 기상 알람을 예약합니다.
3. 홈 또는 REM 큐 탭에서 pending 알림 수를 확인합니다.

## 참고

- REM 큐 시간은 과거 수면 패턴 기반 예측이며, 실시간 REM 감지가 아닙니다.
- 기상 알람 추천은 예측 기반이며, 실시간 수면 단계 감지가 아닙니다.
- 커스텀 `.caf` 사운드 파일 이름은 코드에 정의되어 있지만, 실제 파일이 없으면 기본 알림음으로 안전하게 대체됩니다.

