# Monoscope 한국어 학습 가이드

작성일: 2026-08-09

이 가이드는 관측 가능성을 처음 접하는 개발자가 로컬 환경에서 데이터를 보내는 단계부터, SRE가 쿼리·경보·장애 대응을 자동화하고 기여자가 Haskell 내부 구조를 이해하는 단계까지 이어지는 학습 경로입니다.

## 학습 순서

1. [설치와 첫 텔레메트리](01_getting_started.md) — Docker Compose, 필수 환경 변수, CLI 인증, 첫 데이터 확인
2. [OpenTelemetry와 KQL 실습](02_telemetry_and_queries.md) — signal·resource·span 이해, 계측, 검색과 집계
3. [운영·보안·장애 대응](03_operations.md) — 모니터, 대시보드, 이상 탐지, 백업, 성능, 보안
4. [아키텍처와 고급 개발](04_architecture_and_development.md) — Haskell 실행 흐름, 저장소 구조, 테스트, 확장 지점
5. [Haskell 텔레메트리 분석 실습](examples/README.md) — CSV 이벤트에서 서비스별 오류율과 p95를 계산하고 임계치 초과를 CI 실패로 변환

## 이 프로젝트가 해결하는 문제

분산 시스템은 로그만 보거나 메트릭만 보아서는 원인을 찾기 어렵습니다. Monoscope는 OpenTelemetry로 들어온 로그·트레이스·메트릭을 공통 문맥으로 연결하고, S3 호환 객체 스토리지에 장기간 저장하며, KQL·자연어·CLI·MCP로 탐색하게 합니다. 예약 에이전트와 모니터는 반복적인 이상 탐지 및 보고 과정을 자동화합니다.

## 먼저 알아둘 용어

| 용어 | 뜻 | Monoscope에서의 역할 |
|---|---|---|
| Observability | 외부 출력으로 시스템 내부 상태를 추론하는 능력 | 로그·메트릭·트레이스의 상관관계로 장애 원인을 추적 |
| OpenTelemetry(OTel) | 텔레메트리 생성·전파·내보내기의 공개 표준 | 애플리케이션과 Monoscope 수집기 사이의 공통 규격 |
| OTLP | OTel 데이터를 전달하는 프로토콜 | 기본 gRPC 수집 포트 `4317` 사용 |
| Trace / Span | 한 요청의 전체 흐름 / 개별 작업 단위 | 서비스 사이 병목과 오류 지점을 연결 |
| Resource | 텔레메트리를 만든 대상의 속성 | `service.name`, 배포 환경 등 검색 축 제공 |
| KQL | 이벤트 필터·집계를 표현하는 질의 언어 | UI와 CLI에서 재현 가능한 검색·메트릭 계산에 사용 |
| p95 | 값의 95%가 그 이하인 백분위수 | 평균이 숨기는 느린 요청 꼬리를 관찰 |
| MCP | AI 클라이언트가 외부 도구를 호출하는 공개 규약 | Monoscope 기능을 에이전트 도구로 노출 |

## 권장 학습 환경

- Docker Engine과 Docker Compose
- 최소 4GB 여유 메모리
- 웹 UI용 `8080`, OTLP gRPC용 `4317` 포트
- CLI 실습용 `curl`, `jq`
- 개발·예제용 GHC/GHCup과 `runghc`

프로덕션 비밀 값은 저장소나 Compose 파일에 직접 기록하지 말고 비밀 관리자 또는 권한이 제한된 `.env`를 사용하세요.

## 빠른 검증 체크리스트

- [ ] `docker-compose ps`에서 필요한 서비스가 정상 상태인가?
- [ ] 기본 비밀번호 `changeme`를 변경했는가?
- [ ] 테스트 이벤트에 `service.name`이 들어 있는가?
- [ ] CLI `auth status`가 올바른 API와 프로젝트를 가리키는가?
- [ ] 시간 범위와 타임존을 확인한 뒤 검색했는가?
- [ ] 경보에 대응 절차와 소유자가 연결되어 있는가?

## 공식 자료

- [원본 README](../README.md)
- [한국어 README](../README_kor.md)
- [공식 시작 문서](../docs/getting-started.md)
- [CLI 레퍼런스](../docs/cli.md)
- [환경 설정](../docs/configuration.md)
- [MCP 레퍼런스](../docs/mcp.md)
- [개발 문서](../docs/DEVELOPMENT.md)

명령과 환경 변수는 저장소 현재 버전을 기준으로 작성했습니다. 클라우드 URL, 가격, 지원 기능과 설치 스크립트는 실행 시점의 공식 문서를 다시 확인하세요.
