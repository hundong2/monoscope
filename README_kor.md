<div align="center">

<img src="/docs/monoscope.svg" alt="Monoscope 로고" width="250" />

### S3 스토리지를 사용하는 오픈 소스 관측 가능성 플랫폼

S3 버킷에 저장된 로그, 트레이스, 메트릭을 수집하고 탐색합니다. 자연어로 질의하고, 이상 징후를 탐지해 일간·주간 보고서를 보내는 AI 에이전트를 만들 수 있습니다.

[![GitHub Release](https://img.shields.io/github/v/release/monoscope-tech/monoscope?include_prereleases)](https://github.com/monoscope-tech/monoscope/releases)
[![License](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)
[![Haskell](https://img.shields.io/badge/Built%20with-Haskell-5e5086?logo=haskell)](https://www.haskell.org/)

[**웹사이트**](https://monoscope.tech) · [**플레이그라운드**](https://app.monoscope.tech/p/00000000-0000-0000-0000-000000000000/log_explorer) · [**Discord**](https://discord.gg/BSFCaUHxt4) · [**문서**](https://docs.monoscope.tech)

**언어:** [English](README.md) | [한국어](README_kor.md) · [한국어 학습 가이드](guide/README.md)

</div>

## 목차

- [Monoscope란?](#monoscope란)
- [클라우드와 자체 호스팅](#클라우드와-자체-호스팅)
- [빠른 시작](#빠른-시작)
- [CLI](#cli)
- [MCP 서버](#mcp-서버)
- [연동](#연동)
- [자연어 질의](#자연어-질의)
- [AI 에이전트와 보고서](#ai-에이전트와-보고서)
- [아키텍처](#아키텍처)
- [비교](#비교)
- [스크린샷](#스크린샷)
- [문서와 로드맵](#문서와-로드맵)
- [커뮤니티와 라이선스](#커뮤니티와-라이선스)

## Monoscope란?

Monoscope는 텔레메트리 데이터를 S3 호환 스토리지에 저장하는 오픈 소스 관측 가능성(observability) 플랫폼입니다. 직접 호스팅하거나 [클라우드 서비스](https://monoscope.tech)를 사용할 수 있습니다.

**핵심 기능:**

- **S3 스토리지** — 자체 S3 버킷에 수년치 로그, 메트릭, 트레이스를 경제적으로 저장
- **자연어 질의** — LLM을 통해 평범한 영어 문장으로 데이터 검색
- **AI 에이전트** — 일정에 따라 실행되어 이상 징후와 중요한 인사이트를 탐지
- **이메일 보고서** — 주요 이벤트와 이상 징후를 일간·주간 요약으로 수신
- **OpenTelemetry 네이티브** — 750개 이상의 연동을 기본 지원
- **라이브 테일** — 로그와 트레이스를 실시간 스트리밍
- **통합 뷰** — 로그, 메트릭, 트레이스, 세션 리플레이를 한곳에서 연계

## 클라우드와 자체 호스팅

두 방식 모두 사용자가 자신의 S3 버킷을 제공하므로 데이터 소유권을 유지합니다.

| 항목 | 클라우드 | 자체 호스팅 |
|---|---|---|
| 스토리지 | 사용자 S3 버킷 | 사용자 S3 버킷 |
| 컴퓨팅 | Monoscope가 관리 | 사용자가 관리 |
| 인증 및 SSO | 기본 제공 | 직접 구성 |
| 알림 채널 | Slack, PagerDuty 등 | 기본 이메일 |
| 가격 | [사용량 기반](https://monoscope.tech/pricing) | 무료(AGPL-3.0) |

[클라우드에서 무료로 시작](https://monoscope.tech)하거나 아래 절차로 자체 호스팅할 수 있습니다.

## 빠른 시작

```bash
git clone https://github.com/monoscope-tech/monoscope.git
cd monoscope
docker-compose up
```

`http://localhost:8080`에 접속합니다. 기본 계정은 `admin/changeme`이며 운영 환경에서는 반드시 변경해야 합니다.

### 테스트 데이터 보내기

```bash
monoscope auth login
monoscope send-event -m "Hello from Monoscope"
monoscope telemetrygen --kind=trace --rate=5 --count=50
```

더 자세한 설치, 환경 설정, 첫 질의 과정은 [한국어 학습 가이드](guide/README.md)를 참고하세요.

## CLI

Monoscope CLI로 로그 검색, 메트릭 질의, 모니터·대시보드 관리, 이슈 분류를 터미널에서 수행할 수 있습니다.

```bash
curl https://monoscope.tech/install.sh | sh
monoscope auth login
```

전체 명령은 [CLI 레퍼런스](docs/cli.md)에 있습니다.

### 에이전트형 파이프라인

각 CLI 명령은 안정적인 JSON envelope을 내보내므로 서비스 탐색 → 검색 → 장애 분류를 연결할 수 있습니다.

```bash
# 1. 가장 활발한 서비스 확인
SVC=$(monoscope facets resource.service.name --top 1 \
        | jq -r '.["resource.service.name"][0].value')

# 2. 해당 서비스의 오류 이벤트 ID 하나 선택
ID=$(monoscope logs search 'severity.text=="error"' \
        --service "$SVC" --first --id-only)

# 3. 앞뒤 5분의 이벤트와 트레이스별 오류 요약 조회
monoscope events context --window 5m --summary \
  --at "$(monoscope events get "$ID" | jq -r .timestamp)" \
  | jq '.traces | sort_by(-.error_count) | .[0:3]'

# 4. 원인 가설을 세웠다면 열린 이슈 확인 처리
monoscope issues list --service "$SVC" --status open \
  | jq -r '.data[].id' | head -3 \
  | xargs -I {} monoscope issues ack {}
```

| 명령 | 출력 envelope |
|---|---|
| `facets [FIELD]` | `{<field_path>: [{value, count}, ...]}` |
| `events search` 및 `logs`/`traces` | `{events: [...], count, has_more, cursor}` |
| `events context --summary` | `{events, count, traces: [{trace_id, services, span_count, error_count}]}` |
| `issues list`, `monitors list` 등 | `{data: [...], pagination: {has_more, total, cursor, page, per_page}}` |
| `auth status`(에이전트 모드) | `{authenticated, method, api_url, project}` |

`MONOSCOPE_AGENT_MODE=1` 또는 `--agent`를 사용하면 JSON 출력을 강제하고 대화형 프롬프트를 끕니다. `CI`나 `CLAUDE_CODE` 환경에서는 자동 감지됩니다.

### Claude Code Skills

Monoscope CLI를 사용해 장애 조사, 경보 분류, KQL 작성을 수행하는 스킬을 설치할 수 있습니다.

```bash
claude plugin marketplace add monoscope-tech/skills
claude plugin install monoscope-skills@monoscope-skills

# Cursor, Cline, Copilot 등
npx skills add monoscope-tech/skills
```

설치 후 Claude Code를 다시 시작합니다. 전체 목록과 문서는 [monoscope-tech/skills](https://github.com/monoscope-tech/skills)를 참고하세요.

## MCP 서버

Monoscope는 `/api/v1/mcp`에서 [Model Context Protocol](https://modelcontextprotocol.io/) 서버를 제공합니다. MCP 클라이언트는 이벤트 검색, 모니터·대시보드 관리, 이슈 분류와 `search_events_nl`, `analyze_issue` 같은 복합 워크플로를 실행할 수 있습니다.

```json
{
  "mcpServers": {
    "monoscope": {
      "url": "https://api.monoscope.tech/api/v1/mcp",
      "headers": { "Authorization": "Bearer YOUR_API_KEY" }
    }
  }
}
```

공개 REST 엔드포인트는 `list_monitors`, `search_events`, `mute_monitor`처럼 동사 우선 도구로 자동 등록됩니다. 자세한 내용은 [MCP 레퍼런스](docs/mcp.md)를 참고하세요.

## 연동

### 애플리케이션 자동 계측

<details>
<summary><b>Python</b></summary>

```bash
pip install opentelemetry-distro opentelemetry-exporter-otlp
opentelemetry-bootstrap -a install
OTEL_SERVICE_NAME="my-app" \
OTEL_EXPORTER_OTLP_ENDPOINT="http://localhost:4317" \
opentelemetry-instrument python myapp.py
```

</details>

<details>
<summary><b>Node.js</b></summary>

```bash
npm install --save @opentelemetry/auto-instrumentations-node
OTEL_SERVICE_NAME="my-app" \
OTEL_EXPORTER_OTLP_ENDPOINT="http://localhost:4317" \
node --require @opentelemetry/auto-instrumentations-node/register app.js
```

</details>

<details>
<summary><b>Java</b></summary>

```bash
curl -L https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/latest/download/opentelemetry-javaagent.jar -o otel-agent.jar
OTEL_SERVICE_NAME="my-app" \
OTEL_EXPORTER_OTLP_ENDPOINT="http://localhost:4317" \
java -javaagent:otel-agent.jar -jar myapp.jar
```

</details>

<details>
<summary><b>Kubernetes</b></summary>

```bash
kubectl apply -f https://github.com/open-telemetry/opentelemetry-operator/releases/latest/download/opentelemetry-operator.yaml

kubectl apply -f - <<EOF
apiVersion: opentelemetry.io/v1alpha1
kind: Instrumentation
metadata:
  name: my-instrumentation
spec:
  exporter:
    endpoint: http://monoscope:4317
  propagators:
    - tracecontext
    - baggage
EOF
```

</details>

## 자연어 질의

- “지난 한 시간 동안 payment 서비스에서 발생한 모든 오류를 보여 줘.”
- “어제 응답 시간이 급증한 원인이 무엇인가?”
- “p99 지연 시간이 가장 높은 엔드포인트는 어디인가?”

LLM이 만든 질의는 실행 전에 시간 범위, 필터, 집계 기준을 검토하세요. 정확한 자동화와 재현 가능한 운영 절차에는 KQL을 사용하는 편이 안전합니다.

## AI 에이전트와 보고서

- **예약 분석** — 시간별, 일별, 주별 등 정의한 간격으로 실행
- **이상 탐지** — 로그, 메트릭, 트레이스에서 비정상 패턴 노출
- **이메일 보고서** — 중요한 이벤트와 인사이트 요약 전송
- **관찰 대상 지정** — 특정 서비스, 오류 유형, 메트릭에 집중하도록 구성

## 아키텍처

```mermaid
graph LR
    A[애플리케이션] -->|로그/메트릭/트레이스| B[수집 API]
    B --> C[TimeFusion 엔진]
    C --> D[(S3 스토리지)]
    D --> E[질의 엔진]
    E --> F[대시보드]
    D --> G[AI 에이전트 스케줄러]
    G -->|LLM 분석| H[이상 탐지]
    H --> I[이메일 보고서]
    H --> J[알림 채널]
```

### 프로젝트 구조

- **`app/`** — WAI/Yesod 기반 Haskell 서버 실행 파일
- **`cli/`** — 프로젝트 관리, 데이터 질의, 자동화용 명령줄 인터페이스
- **`web-components/`** — 대시보드와 로그 탐색기용 Web Components
- **`src/`** — 공유 타입, 유틸리티, 비즈니스 로직을 내보내는 핵심 Haskell 라이브러리

### TimeFusion 기반

Monoscope는 관측 가능성 워크로드를 위한 오픈 소스 시계열 데이터베이스 [TimeFusion](https://github.com/monoscope-tech/timefusion)을 기반으로 합니다.

| 특징 | 설명 |
|---|---|
| S3 네이티브 | 데이터가 사용자 버킷에 있어 공급자 종속을 줄임 |
| PostgreSQL 호환 | 일반 PostgreSQL 클라이언트와 드라이버 사용 |
| 초당 50만 개 이상 이벤트 | Apache Arrow 기반 열 지향 스토리지 |
| S3 비용 중심 | 고가의 독점 스토리지 대신 객체 스토리지 활용 |

## 비교

| 기능 | Monoscope | Datadog | Elastic | Prometheus |
|---|---|---|---|---|
| S3/객체 스토리지 | 네이티브 | 미지원 | 미지원 | 미지원 |
| 자연어 질의 | 지원 | 지원 | 지원 | 미지원 |
| AI 에이전트와 보고서 | 내장 | 추가 기능 | 미지원 | 미지원 |
| 오픈 소스 | AGPL-3.0 | 아니요 | 예 | 예 |
| 자체 호스팅 | 가능 | 불가 | 가능 | 가능 |

비교 표는 원문 프로젝트가 제시한 요약이며, 제품별 현재 기능과 라이선스는 도입 시점에 다시 확인하세요.

## 스크린샷

### 로그 탐색기 통합 뷰

<img src="https://github.com/user-attachments/assets/6175c23b-f3ac-450a-9ae3-4b86371f4f54" alt="로그 탐색기 메인 화면" width="100%" />

### 트레이스 문맥 연동

<img src="https://github.com/user-attachments/assets/baf78e6f-2b75-4b6f-be56-94a0b3da9f31" alt="트레이스 문맥을 포함한 로그 탐색기" width="100%" />

### 대시보드 분석

<img src="https://github.com/user-attachments/assets/3dae136a-e627-4278-91a1-81c5af5f8cd6" alt="대시보드 분석 화면" width="100%" />

## 문서와 로드맵

- [한국어 학습 가이드](guide/README.md)
- [시작 가이드](docs/getting-started.md)
- [CLI 레퍼런스](docs/cli.md)
- [MCP 서버](docs/mcp.md)
- [환경 설정](docs/configuration.md)
- [Kubernetes 가이드](docs/kubernetes.md)
- [개발 가이드](docs/DEVELOPMENT.md)

로드맵에는 기본 제공 대시보드 확대, AIOps 워크플로 빌더, TimeFusion 전환, 메트릭 집계 규칙, 다중 테넌트 워크스페이스, 알림 채널 확대가 포함됩니다. 진행 상태는 [공개 로드맵](https://github.com/monoscope-tech/monoscope/projects)에서 확인하세요.

## 커뮤니티와 라이선스

- [Discord](https://discord.gg/BSFCaUHxt4)
- [Issues](https://github.com/monoscope-tech/monoscope/issues)
- [Twitter](https://x.com/monoscope-tech)

이 프로젝트는 AGPL-3.0으로 배포됩니다. 자세한 내용은 [LICENSE](LICENSE)를 확인하세요. 상업용 라이선스 문의는 [hello@monoscope.tech](mailto:hello@monoscope.tech)로 보낼 수 있습니다.

---

> 이 문서는 원본 [README.md](README.md)의 한국어 번역본입니다. 제품 기능, 가격, 설치 스크립트와 클라우드 엔드포인트는 변경될 수 있으므로 실제 도입 전 공식 문서를 확인하세요.
