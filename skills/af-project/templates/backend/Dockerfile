# syntax=docker/dockerfile:1
FROM rust:1.100.1-alpine AS builder
RUN apk add --no-cache musl-dev build-base cmake perl
WORKDIR /app

# sqlx::query! macros compile against the committed `.sqlx/` cache (`cargo sqlx prepare`),
# so image builds never need a live database.
ENV SQLX_OFFLINE=true

# Build context is filtered by .dockerignore (target/, .env).
COPY . .

RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/app/target \
    cargo build --release --locked && cp target/release/backend /app/backend-bin

FROM alpine:3.25 AS runner
RUN apk add --no-cache ca-certificates && adduser -D -H -u 10001 app
WORKDIR /app

COPY --from=builder /app/backend-bin /app/backend
USER app
EXPOSE 8000
CMD ["/app/backend"]
