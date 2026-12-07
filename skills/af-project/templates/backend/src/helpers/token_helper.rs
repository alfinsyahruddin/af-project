use chrono::Utc;
use jsonwebtoken::{Algorithm, DecodingKey, EncodingKey, Header, Validation, decode, encode};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::{
    entities::{app_config::AppConfig, app_error::AppError},
    enums::{token_type::TokenType, user_role::UserRole},
};

#[derive(Clone, Debug, Deserialize, Serialize)]
pub struct Claims {
    pub sub: Uuid,
    pub role: UserRole,
    pub token_type: TokenType,
    pub sid: Uuid,
    pub iat: i64,
    pub exp: i64,
}

/// Signs an HS256 access or refresh token for an active session.
pub fn encode_token(
    user_id: Uuid,
    role: UserRole,
    token_type: TokenType,
    session_id: Uuid,
    config: &AppConfig,
) -> Result<String, AppError> {
    let ttl_seconds = match token_type {
        TokenType::Access => config.access_token_expiration_seconds,
        TokenType::Refresh => config.refresh_token_expiration_seconds,
    };
    let ttl = i64::try_from(ttl_seconds).map_err(|_| AppError::Internal)?;
    let issued_at = Utc::now().timestamp();
    let claims = Claims {
        sub: user_id,
        role,
        token_type,
        sid: session_id,
        iat: issued_at,
        exp: issued_at.checked_add(ttl).ok_or(AppError::Internal)?,
    };

    let key = EncodingKey::from_secret(config.jwt_secret.as_bytes())?;
    encode(&Header::new(Algorithm::HS256), &claims, &key).map_err(AppError::from)
}

/// Decodes and validates an HS256 token, accepting an optional `Bearer ` prefix.
pub fn decode_token(token: &str, config: &AppConfig) -> Result<Claims, AppError> {
    let token = token.trim();
    let bearer_token = token.strip_prefix("Bearer ").unwrap_or(token);
    let key = DecodingKey::from_secret(config.jwt_secret.as_bytes())?;
    decode::<Claims>(bearer_token, &key, &Validation::new(Algorithm::HS256))
        .map(|token| token.claims)
        .map_err(|_| AppError::unauthorized("Invalid or expired token"))
}
