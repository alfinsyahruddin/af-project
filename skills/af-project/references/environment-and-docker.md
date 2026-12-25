# Environment Configuration & Container Orchestration

Maintain a strict separation between host development configuration, container orchestration settings, and production secrets.

---

## 1. Dual Environment Template Architecture

> [!CAUTION]
> Never commit `.env` or `.env.docker` files containing active secrets to version control. Only commit `.env.example` and `.env.docker.example` templates with placeholder values.

Every project maintains dedicated templates for host development and container execution:

| Committed Template | Local Target File | Target Runtime Environment |
| :--- | :--- | :--- |
| `backend/.env.example` | `backend/.env` | Backend API running directly on the host machine |
| `backend/.env.docker.example` | `backend/.env.docker` | Backend API running inside Docker Compose |
| `frontend/.env.example` | `frontend/.env` | SvelteKit Vite dev server running on the host |
| `frontend/.env.docker.example` | `frontend/.env.docker` | Frontend image build arguments and browser client values |

The root `.gitignore` excludes `.env` and `.env.*` and keeps the two `*.example` templates ([Setup](setup-project.md#phase-1-repository-root--manifests)).

---

## 2. Host vs. Container Configuration Matrix

| Variable | Host Development (`backend/.env`) | Container Execution (`backend/.env.docker`) | Rationale |
| :--- | :--- | :--- | :--- |
| `BIND_ADDRESS` | `127.0.0.1` | `0.0.0.0` | Containers require `0.0.0.0` to accept forwarded Docker traffic |
| `PORT` | `8000` | `8000` | Standard HTTP listening port |
| `DATABASE_URL` | `postgres://...127.0.0.1:5432/app` | `postgres://...postgres:5432/app` | Container resolves service name `postgres` via Docker internal DNS |
| `REDIS_URL` | `redis://127.0.0.1:6379` | `redis://...redis:6379` | Container resolves service name `redis` via Docker internal DNS |
| `APP_NAME` | required | required | Used in startup logs |
| `JWT_SECRET` | required secret | required secret | Signs tokens |
| `ACCESS_TOKEN_EXPIRATION_SECONDS` | e.g. `900` | e.g. `900` | Access token lifetime |
| `REFRESH_TOKEN_EXPIRATION_SECONDS` | e.g. `604800` | e.g. `604800` | Refresh token and session lifetime |
| `CORS_ALLOWED_ORIGIN` | `http://localhost:3000` | `http://localhost:3000` | Comma-separated browser origins |
| `RUST_LOG` | `info` | `info` | Log level |
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` | n/a | required | Read by the Compose `postgres` service; must match `DATABASE_URL` |
| `REDIS_PASSWORD` | n/a | required | Read by the Compose `redis` service; must match `REDIS_URL` |

`PUBLIC_API_BASE_URL` lives in `frontend/.env` and `frontend/.env.docker`, and is `http://127.0.0.1:8000` in both: the **browser must reach the host machine**, not the internal Docker network. The JWT and Redis rows apply only with [auth components](backend/optional-components.md).

### Frontend Public Environment Variables
> [!IMPORTANT]
> Variables prefixed with `PUBLIC_` are bundled directly into client JavaScript code. Never place secret API keys, private database passwords, or JWT secrets in `PUBLIC_` variables.

[`vite.config.ts`](../templates/frontend/vite.config.ts) exposes only `VITE_` and `PUBLIC_` variables to client code.

---

## 3. Docker Compose Orchestration (`docker-compose.yml`)

The [`Compose template`](../templates/docker-compose.yml) defines the stateful services (PostgreSQL 19, Redis 8), health checks, and containerized application images. Its doubled dollar signs defer shell variable expansion until container startup. Database and cache ports are published on `127.0.0.1` only, so they are never reachable from the network.

---

## 4. Multi-Stage Dockerfile Patterns

### Backend Dockerfile (`backend/Dockerfile`)
The [`backend Dockerfile`](../templates/backend/Dockerfile) builds with `--locked` and `SQLX_OFFLINE=true`, so `sqlx::query!` macros compile against the committed `.sqlx/` cache instead of a live database (regenerate it with `cargo sqlx prepare` whenever a query or migration changes). Migrations are part of the build context so `sqlx::migrate!()` can embed them. The runtime image runs as an unprivileged user.

Both `backend/` and `frontend/` ship a `.dockerignore` (from the templates) so host `target/`, `node_modules/`, `build/` and `.env` files never enter the build context.

### Frontend Dockerfile (`frontend/Dockerfile`)
For **CSR** and **SSG**, the [`frontend Dockerfile`](../templates/frontend/Dockerfile) builds static assets with Bun and serves them from Nginx. For **SSR** or **Hybrid**, replace the Nginx runner stage with a Node or Bun runtime stage running the built server entrypoint (e.g., `node build`) and omit `nginx.conf`.

### Frontend Nginx Configuration (`frontend/nginx.conf`, CSR/SSG only)
The [`nginx.conf`](../templates/frontend/nginx.conf) provides the SPA fallback (for CSR), caches content-hashed `/_app/immutable/` files for a year, and serves `index.html` with `Cache-Control: no-cache` so deploys are picked up immediately.

The adapter and runner stage follow the [rendering mode](frontend/foundations.md#configuration-per-mode).
