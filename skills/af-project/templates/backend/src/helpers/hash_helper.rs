use argon2::{
    Argon2,
    password_hash::{PasswordHasher, PasswordVerifier, phc::PasswordHash},
};

use crate::entities::app_error::AppError;

/// Hashes a password with Argon2id and a random salt.
///
/// Argon2 is CPU-heavy: call it from request handlers through `actix_web::web::block`.
pub fn hash_password(password: &str) -> Result<String, AppError> {
    Argon2::default()
        .hash_password(password.as_bytes())
        .map(|hash| hash.to_string())
        .map_err(|error| {
            log::error!("password hashing error: {error}");
            AppError::Internal
        })
}

/// Verifies a password against a stored PHC hash string.
///
/// Argon2 is CPU-heavy: call it from request handlers through `actix_web::web::block`.
pub fn verify_password(password: &str, password_hash: &str) -> Result<bool, AppError> {
    let parsed_hash = PasswordHash::new(password_hash).map_err(|error| {
        log::error!("stored password hash is invalid: {error}");
        AppError::Internal
    })?;
    Ok(Argon2::default()
        .verify_password(password.as_bytes(), &parsed_hash)
        .is_ok())
}
