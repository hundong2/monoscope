# Haskell 텔레메트리 오류율 실습

## 학습 목표

Monoscope의 핵심 언어인 Haskell로 작은 텔레메트리 집계기를 실행합니다. CSV 이벤트를 서비스별로 묶어 요청 수, 오류율, p95 지연을 계산하고 임계치 초과 시 비정상 종료하여 CI gate로 사용할 수 있습니다.

이 예제는 Monoscope 서버의 성능을 재현하는 코드가 아니라 관측 데이터 처리 개념을 익히는 독립형 toy example입니다.

## 요구 사항

- GHC/GHCup에 포함된 `runghc`
- 외부 Haskell package는 필요 없음

## 실행

```bash
runghc guide/examples/telemetry_summary.hs \
  guide/examples/sample_events.csv 5
```

두 번째 인자는 허용 오류율(%)입니다. 샘플 데이터에는 임계치를 넘는 서비스가 있으므로 요약을 출력한 뒤 exit code `1`로 종료됩니다.

PowerShell에서 exit code 확인:

```powershell
runghc guide/examples/telemetry_summary.hs guide/examples/sample_events.csv 5
$LASTEXITCODE
```

성공 경로도 확인합니다.

```bash
runghc guide/examples/telemetry_summary.hs \
  guide/examples/sample_events.csv 60
```

## CSV 형식

```text
timestamp,service,status,duration_ms
2026-08-09T10:00:00Z,checkout-api,200,120
```

- `status >= 500`이면 오류로 계산합니다.
- p95는 정렬된 표본에서 nearest-rank 방식으로 계산합니다.
- 잘못된 행은 행 번호와 함께 보고하며 계산에서 제외합니다.
- 실제 운영 분석에서는 sampling, 누락 데이터, retry 중복과 최소 표본 수를 추가로 다뤄야 합니다.

## 확장 과제

1. `deployment.environment` 열을 추가해 환경별로 집계합니다.
2. 최소 요청 수가 20보다 적으면 경보하지 않도록 변경합니다.
3. 고정 임계치 대신 이전 시간 창 대비 변화율을 계산합니다.
4. JSON 출력을 추가해 CI artifact나 대시보드 입력으로 사용합니다.
5. QuickCheck로 오류율과 percentile 함수의 성질을 검증합니다.
