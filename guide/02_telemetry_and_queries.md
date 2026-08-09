# 02. OpenTelemetry와 KQL 실습

## 목표

좋은 텔레메트리의 형태를 이해하고, UI와 CLI에서 같은 결과를 재현하는 KQL 질의를 작성합니다.

## 1. 세 신호를 연결하기

- 로그는 특정 시점의 상세한 사건을 설명합니다.
- 메트릭은 긴 시간 범위의 추세와 임계치 판단에 적합합니다.
- 트레이스는 하나의 요청이 여러 서비스를 통과하는 경로와 지연을 보여 줍니다.

세 신호가 같은 `service.name`, 환경, 버전, trace ID를 공유해야 상호 이동과 원인 추적이 쉬워집니다. 사용자 이메일, 인증 토큰, 원문 요청 본문처럼 민감하거나 cardinality가 큰 값은 속성으로 무분별하게 보내지 마세요.

## 2. 자동 계측

Python 예시:

```bash
pip install opentelemetry-distro opentelemetry-exporter-otlp
opentelemetry-bootstrap -a install

OTEL_SERVICE_NAME="checkout-api" \
OTEL_RESOURCE_ATTRIBUTES="deployment.environment=dev,service.version=1.0.0" \
OTEL_EXPORTER_OTLP_ENDPOINT="http://localhost:4317" \
opentelemetry-instrument python app.py
```

Node.js 예시:

```bash
npm install --save @opentelemetry/auto-instrumentations-node

OTEL_SERVICE_NAME="checkout-api" \
OTEL_EXPORTER_OTLP_ENDPOINT="http://localhost:4317" \
node --require @opentelemetry/auto-instrumentations-node/register app.js
```

운영에서는 exporter의 TLS, 인증 header, retry, queue 크기와 샘플링 정책을 명시적으로 검토합니다.

## 3. 검색에서 집계로

정확한 필드 이름은 프로젝트 schema에서 먼저 찾습니다.

```bash
monoscope schema
monoscope facets resource.service.name --top 20
```

```bash
# 오류 로그
monoscope logs search 'severity.text=="error"' \
  --service checkout-api --since 30m

# 본문에 특정 문구가 포함된 이벤트
monoscope logs search 'body has "timeout"' --since 2h

# 서비스별 이벤트 수
monoscope metrics query 'summarize count() by resource.service.name' --since 1h

# 서비스별 p99 지연 시간
monoscope metrics query \
  'summarize p99(duration) by resource.service.name' --since 30m
```

KQL 필드와 함수는 서버 버전에 따라 달라질 수 있습니다. 질의를 모니터나 자동화에 넣기 전에 UI에서 결과 schema와 단위를 검증하세요.

## 4. 장애 조사 흐름

```bash
monoscope issues list --status open --json
monoscope logs search 'severity.text=="error"' \
  --service checkout-api --first --id-only
monoscope events context --at <timestamp> --window 5m --summary
monoscope traces get <trace-id>
```

시간 순서로 “무엇이 먼저 변했는가”를 확인하고, 상관관계를 곧바로 인과관계로 단정하지 않습니다. 배포 버전, 설정 변경, 외부 의존성 상태를 함께 대조합니다.

## 5. 자연어 질의 검수

자연어 검색은 탐색 시작점으로 유용하지만 다음을 반드시 확인합니다.

- 시간 범위와 타임존
- 서비스·환경 필터
- `and`/`or` 결합과 부정 조건
- 집계 분모와 누락 데이터
- latency 단위와 percentile

반복 실행하거나 경보에 사용할 질의는 검수한 KQL로 저장하고 버전 관리하세요.

## 6. 실습 과제

1. `checkout-api`와 `payment-api`라는 두 서비스의 테스트 trace를 생성합니다.
2. 한 서비스에만 오류 로그를 섞습니다.
3. 서비스별 오류 수와 지연 시간 p95/p99를 비교합니다.
4. 가장 느린 trace를 열어 병목 span을 찾습니다.
5. 같은 분석을 CLI 명령으로 기록해 다른 팀원이 재현하게 합니다.

다음으로 [03. 운영·보안·장애 대응](03_operations.md)을 진행하세요.
