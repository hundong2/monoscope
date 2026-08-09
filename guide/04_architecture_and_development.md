# 04. 아키텍처와 고급 개발

## 목표

코드의 주요 경계를 이해하고, 안전하게 빌드·테스트·확장할 수 있는 개발 흐름을 익힙니다.

## 1. 실행 흐름

```text
애플리케이션
  → OTLP/HTTP 수집
  → Haskell 요청 처리와 정규화
  → 저장·index 및 background job
  → KQL/REST 질의
  → UI·CLI·MCP
  → 모니터·이슈·알림·보고서
```

trace ID, resource 속성과 timestamp가 수집 단계에서 잘못 정규화되면 이후 상관 분석이 복구하기 어렵습니다. 입력 경계의 schema 검증, 시간 단위, 오류 처리와 backpressure를 우선 확인하세요.

## 2. 주요 디렉터리

| 경로 | 역할 | 살펴볼 지점 |
|---|---|---|
| `app/` | 서버 binary 진입점 | 프로세스 시작, 구성 로딩, route 연결 |
| `src/` | 핵심 Haskell 라이브러리 | handler, model, telemetry 처리, background job |
| `cli/` | Haskell CLI | 명령 parsing, HTTP client, JSON envelope, renderer |
| `shared/` | 공유 Haskell package | 서버·CLI 공통 타입과 규칙 |
| `web-components/` | TypeScript UI component | 대시보드와 탐색 UI, 프런트엔드 build |
| `static/` | 정적 asset·migration·locale | DB schema 변경과 배포 asset |
| `proto/` | OpenTelemetry protobuf | OTLP 메시지 계약 |
| `test/` | 단위·통합 테스트 | 순수 로직, DB·gRPC·CLI 경계 |
| `docs/` | 운영·개발 문서 | 기능 변경 시 함께 갱신할 계약 |

## 3. 개발 환경

GHCup으로 Haskell toolchain을 설치하고 PostgreSQL/TimescaleDB, LLVM, libpq를 준비합니다. 버전은 `cabal.project`, `package.yaml`, CI 구성을 우선 기준으로 삼습니다.

```bash
cabal build
cabal run monoscope-server

# 또는 프로젝트가 제공하는 Stack 흐름
stack build
stack run
```

```bash
make timescaledb-docker
```

## 4. 검증 계층

가장 빠르고 격리된 검증부터 실행합니다.

```bash
make fmt
make lint
make test-unit
make test

USE_EXTERNAL_DB=true cabal test integration-tests \
  -j --ghc-options="-O0 -j8" --test-show-details=direct
```

`.githooks/pre-commit`을 사용하려면 clone마다 한 번 설정합니다.

```bash
git config core.hooksPath .githooks
```

Haskell 변경은 formatter, typecheck, 관련 단위 테스트, 통합 경계 순으로 확인합니다. API 응답 구조 변경은 CLI JSON envelope, MCP tool schema, UI consumer와 문서를 모두 점검해야 합니다.

## 5. 확장 지점

### 새 수집 형식

protobuf/HTTP 입력 → 내부 canonical event 변환 → 검증 → 저장 → 검색 round-trip을 테스트합니다. unknown field, 큰 payload, 잘못된 timestamp와 retry 중복을 포함하세요.

### 새 CLI 명령

기존 verb-first 명명, pagination, JSON envelope과 exit code 규칙을 따릅니다. 사람이 보는 출력과 `--json`/agent mode 출력을 분리해 자동화 계약을 깨지 않게 합니다.

### 새 모니터 또는 anomaly 유형

탐지 query뿐 아니라 deduplication, issue lifecycle, notification retry, mute/resolve와 오탐 회귀 테스트를 함께 설계합니다.

### 새 MCP 도구

REST 권한과 동일하거나 더 제한적인 권한을 적용하고 입력 schema, timeout, pagination, destructive action의 명시적 확인을 검토합니다. LLM 설명과 실제 tool result를 구분해 기록합니다.

## 6. 디버깅 원칙

- 최소 재현 입력과 정확한 시간 범위를 먼저 고정합니다.
- request/trace ID 하나를 수집부터 응답까지 추적합니다.
- 순수 변환 로직은 DB 없이 단위 테스트로 분리합니다.
- DB와 외부 API를 포함한 실패는 timeout, retry, idempotency를 확인합니다.
- `MONOSCOPE_DEBUG=1` 또는 CLI `--debug` 출력에는 URL과 민감 정보가 포함될 수 있으므로 공유 전에 마스킹합니다.

## 7. 기여 절차

1. 관련 issue와 기존 문서를 확인합니다.
2. 작은 변경 단위와 테스트 기준을 정합니다.
3. 코드·테스트·문서를 함께 수정합니다.
4. formatter, lint, 단위 테스트와 필요한 통합 테스트를 실행합니다.
5. AGPL-3.0과 기여 정책을 확인합니다.

실제 서비스 코드를 수정하기 전 [Haskell 텔레메트리 분석 실습](examples/README.md)으로 함수 분해, parsing, 집계와 CI exit code를 연습하세요.
