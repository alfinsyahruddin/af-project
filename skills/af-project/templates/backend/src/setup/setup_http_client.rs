use crate::entities::app_error::AppError;
use reqwest::Client;
use std::time::Duration;

pub fn setup_http_client() -> Result<Client, AppError> {
    Client::builder()
        .timeout(Duration::from_secs(30))
        .build()
        .map_err(|error| {
            log::error!("HTTP client initialization error: {error}");
            AppError::Internal
        })
}
