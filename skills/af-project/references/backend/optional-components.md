# Backend Optional Components: Auth, Sessions, & Caching

These optional components provide production-grade authentication, password hashing, and revocable Redis session management. Add them only when project requirements include user accounts and stateful sessions.

---

## 1. Domain Constants, Roles, & Tokens

- Centralized token lifespans and Redis key prefixes are maintained in [`constants/mod.rs`](../../templates/backend/src/constants/mod.rs).
- Database-mapped role enums and domain token types are defined in [`user_role.rs`](../../templates/backend/src/enums/user_role.rs) and [`token_type.rs`](../../templates/backend/src/enums/token_type.rs).

---

## 2. Password Hashing & JWT Lifecycle

- Password hashing using Argon2id is implemented in [`hash_helper.rs`](../../templates/backend/src/helpers/hash_helper.rs). With `argon2` 0.6, `hash_password(password_bytes)` generates the random salt itself; parse stored hashes with `password_hash::phc::PasswordHash`. Hashing is CPU-heavy: call it through `web::block`, never directly on an async worker.
- HMAC-SHA256 token creation (`encode_token`) and claims decoding (`decode_token`) are implemented in [`token_helper.rs`](../../templates/backend/src/helpers/token_helper.rs). `jsonwebtoken` 12 needs an explicit crypto backend (`default-features = false, features = ["rust_crypto"]`), and `EncodingKey::from_secret` / `DecodingKey::from_secret` return `Result`. Token lifetimes come from `AppConfig`, and expiry arithmetic is checked.

> [!CAUTION]
> Never log raw passwords, access tokens, or password hashes in server log streams or error traces.

---

## 3. Revocable Redis Session Tracking

> [!IMPORTANT]
> **Multi-Device Revocation Invariant**: When a user changes their password, changes roles, or deletes their account, the application must immediately revoke every active session across all devices.

To enable multi-device session revocation:
1. Store session ID → user ID mapping at `auth:session:{session_id}`.
2. Maintain a set of active session IDs per user at `auth:user-sessions:{user_id}`.

- Redis connection manager setup is provided in [`setup_redis.rs`](../../templates/backend/src/setup/setup_redis.rs).
- Multi-device session lifecycle methods (creation, validation, single revocation, and global user revocation) are implemented in [`session_service.rs`](../../templates/backend/src/services/session_service.rs). Creation and revocation run as atomic `MULTI` pipelines, so a crash can never leave a session key without its user-set entry (or vice versa), and global revocation deletes every key in a single `DEL`.

---

## 4. Standard Backend Dependencies (`Cargo.toml`)

Use the latest stable crate versions at scaffold time (see [Tech Stack](../tech-stack.md)); the starter declares the versions it was verified against. Add optional crates (`validator`, `async-trait`, ...) only when the first feature needs them.

See the authoritative [backend `Cargo.toml`](../../templates/backend/Cargo.toml) for dependencies and the release profile. Keep version and profile changes there; this reference records the compatibility decision above.
