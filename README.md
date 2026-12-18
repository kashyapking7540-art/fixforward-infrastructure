# FixForward local development

This repository owns local infrastructure and multi-service orchestration for FixForward. Docker Compose has staged profiles for infrastructure, core services, and the complete application.

## Requirements

- Windows 11 with Docker Desktop running Linux containers and WSL 2
- Git and PowerShell 7 or later
- A checkout of each FixForward service under ./fullstack-checkouts (change FIXFORWARD_SOURCE_ROOT in .env to use another location)

The full profile builds images from clean source checkouts. It does not depend on prebuilt Maven target directories.

## Start

```powershell
Copy-Item .env.example .env
# Optional: set OPENAI_API_KEY in .env before exercising AI-backed requests.
.\scripts\local.ps1 config -Profile full
.\scripts\local.ps1 up -Profile full
.\scripts\local.ps1 status -Profile full
```

The helper generates local-only OAuth client secrets and Identity RS256 signing keys if they are blank or still set to the example password. It never prints the generated values. The infrastructure passwords remain those you set in .env so an existing local database volume is not silently locked out. Keep .env private and never reuse these credentials in a deployed environment.

The full profile starts PostgreSQL with a separate database for each service, RabbitMQ, Silo object storage, a configured document bucket, Identity, Gateway, Product, Provider, Repair Request, Matching, AI, Document, Quotation, Booking/Job, Notification, Lifecycle, and the customer frontend. Compose waits for each service's health check before marking startup successful. Published ports bind to loopback.

The core profile starts the customer/provider foundation (Identity, Gateway, Product, Provider, Repair Request, and Matching) with PostgreSQL and RabbitMQ. It omits AI and Document workflows. The default infra profile runs PostgreSQL, RabbitMQ, and Silo only.

## Local endpoints

| Service | URL |
|---|---|
| Customer frontend | http://localhost:8089 |
| API Gateway | http://localhost:8086 |
| Identity | http://localhost:8080 |
| Repair Request | http://localhost:8081 |
| Product | http://localhost:8082 |
| Provider | http://localhost:8083 |
| AI | http://localhost:8084 |
| Quotation | http://localhost:8085 |
| Matching | http://localhost:8186 |
| Lifecycle | http://localhost:8087 |
| Booking/Job | http://localhost:8187 |
| Notification | http://localhost:8188 |
| Document | http://localhost:8189 |
| PostgreSQL | localhost:5432 |
| RabbitMQ AMQP / management | localhost:5672 / http://localhost:15672 |
| Silo S3 API / console | http://localhost:9000 / http://localhost:9001 |

The frontend uses same-origin `/api/` and `/oauth2/` paths; its Nginx server proxies these to the Gateway on the Compose network. The Gateway routes to service names on that same network. Internal JWT issuer and JWKS URLs use Identity's Compose network address. Document Service uses the local Silo bucket provisioned by the one-shot minio-bucket-init service.

## Manage the stack

```powershell
.\scripts\local.ps1 config -Profile infra
.\scripts\local.ps1 up -Profile infra
.\scripts\local.ps1 up -Profile core
.\scripts\local.ps1 up -Profile full
.\scripts\local.ps1 status -Profile full
.\scripts\local.ps1 logs -Profile full
.\scripts\local.ps1 down -Profile full
```

Use the reset action only when you intend to delete PostgreSQL, RabbitMQ, and object-storage data:

```powershell
.\scripts\local.ps1 reset -Profile full
```

## Configuration and acceptance limits

The full profile can start without a hosted AI key, but calls to models that require OpenAI must have OPENAI_API_KEY set. Local email delivery is disabled. OAuth machine clients and signing keys are generated for development only.

A healthy Compose stack is not proof that the complete journey passed. Customer/provider records and technicians still need to be seeded, and MATCHED / NO_ELIGIBLE_PROVIDERS, document extraction, quotation acceptance, booking creation, notification delivery, authorization isolation, and passport/lifecycle behavior must be exercised with real service responses. The dedicated complaints/disputes Case Management API is not part of the current service set. Track the remaining deployed journey in [infrastructure issue #7](https://github.com/FixForward/fixforward-infrastructure/issues/7), local journey and seeding acceptance in [issue #8](https://github.com/FixForward/fixforward-infrastructure/issues/8), and the missing Case Management API in [issue #10](https://github.com/FixForward/fixforward-infrastructure/issues/10).
