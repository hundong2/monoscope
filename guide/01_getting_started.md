# 01. 설치와 첫 텔레메트리

## 목표

Monoscope를 로컬에서 실행하고, CLI로 테스트 이벤트를 보내 UI와 검색 결과에서 확인합니다.

## 1. Docker Compose로 시작

```bash
git clone https://github.com/monoscope-tech/monoscope.git
cd monoscope
docker-compose up -d
docker-compose ps
```

브라우저에서 `http://localhost:8080`을 엽니다. 개발 기본 계정은 `admin/changeme`입니다. 외부에 노출하기 전 반드시 강한 비밀번호로 바꾸고 TLS를 적용하세요.

```bash
docker-compose logs --tail=100 monoscope
docker-compose ps
```

## 2. 핵심 환경 변수

| 변수 | 목적 | 로컬 기본값/주의점 |
|---|---|---|
| `DATABASE_URL` | PostgreSQL/TimescaleDB 접속 | 필수, 운영에서는 `sslmode=require` 권장 |
| `PORT` | HTTP·웹 UI 포트 | `8080` |
| `GRPC_PORT` | OTLP gRPC 수집 포트 | `4317` |
| `HOST_URL` | 외부에서 접근할 기준 URL | 로컬은 `http://localhost:8080` |
| `BASIC_AUTH_USERNAME` | 기본 인증 사용자 | 기본 `admin` |
| `BASIC_AUTH_PASSWORD` | 기본 인증 비밀번호 | 기본값 즉시 변경 |
| `API_KEY_ENCRYPTION_SECRET_KEY` | API 키 암호화 | 32자 이상의 무작위 비밀 값 |
| `OPENAI_API_KEY` | 자연어·AI 기능 | AI 기능을 사용할 때만 설정 |

```bash
cp .env.example .env
openssl rand -hex 32
docker-compose up -d
```

비밀 값은 예제 설정에 직접 기록하지 말고 비밀 관리자나 권한이 제한된 `.env`로 주입합니다.

## 3. CLI 설치와 인증

설치 스크립트는 내려받아 실행하기 전에 내용을 검토하는 것이 안전합니다.

```bash
curl -fsSL https://monoscope.tech/install.sh -o /tmp/install-monoscope.sh
less /tmp/install-monoscope.sh
sh /tmp/install-monoscope.sh
monoscope --help
```

```bash
export MONOSCOPE_PROJECT=<project-uuid>
monoscope auth login --token <api-key>
monoscope auth status --json
```

토큰을 셸 기록, 소스 코드, CI 로그에 남기지 마세요. CI에서는 보호된 secret을 환경 변수로 주입합니다.

## 4. 데이터 보내기

```bash
monoscope send-event -m "Hello from Monoscope"
monoscope telemetrygen --kind=trace --rate=5 --count=50
monoscope telemetrygen --kind=log --count=20
```

UI의 Log Explorer에서 최근 시간 범위를 선택하고 이벤트를 확인합니다. 보이지 않으면 다음 순서로 분리 진단합니다.

1. 애플리케이션이 올바른 `OTEL_EXPORTER_OTLP_ENDPOINT`를 가리키는지 확인합니다.
2. 수집 포트 `4317`에 네트워크로 접근 가능한지 확인합니다.
3. API 키와 프로젝트 ID가 같은 프로젝트에 속하는지 확인합니다.
4. exporter의 batch flush가 끝나기 전에 프로세스가 종료되지 않았는지 확인합니다.
5. 서버 로그의 인증 실패, 역직렬화 실패, DB 연결 실패를 확인합니다.

## 5. 첫 검색

```bash
monoscope logs search 'severity.text=="error"' --since 1h
monoscope facets resource.service.name --top 10
monoscope status --json
```

성공 기준은 UI가 열리는 것만이 아닙니다. 알려진 `service.name`의 테스트 이벤트를 보내고, 동일한 조건으로 CLI에서 다시 찾을 수 있어야 합니다.

## 다음 단계

[02. OpenTelemetry와 KQL 실습](02_telemetry_and_queries.md)에서 실제 애플리케이션을 계측하고 재현 가능한 질의를 만듭니다.
