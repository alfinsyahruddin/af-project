use redis::{AsyncCommands, aio::ConnectionManager};
use uuid::Uuid;

use crate::{
    constants::{SESSION_KEY_PREFIX, USER_SESSIONS_KEY_PREFIX},
    entities::app_error::AppError,
};

#[derive(Clone)]
pub struct SessionService {
    redis: ConnectionManager,
    refresh_ttl_seconds: u64,
}

impl SessionService {
    pub fn new(redis: ConnectionManager, refresh_ttl_seconds: u64) -> Self {
        Self {
            redis,
            refresh_ttl_seconds,
        }
    }

    /// Creates a session and registers it in the user's session set in one atomic round trip.
    pub async fn create_session(&self, user_id: Uuid) -> Result<Uuid, AppError> {
        let session_id = Uuid::new_v4();
        let mut connection = self.redis.clone();
        let ttl = i64::try_from(self.refresh_ttl_seconds).map_err(|_| AppError::Internal)?;
        let session_key = format!("{SESSION_KEY_PREFIX}:{session_id}");
        let user_key = format!("{USER_SESSIONS_KEY_PREFIX}:{user_id}");

        let _: () = redis::pipe()
            .atomic()
            .set_ex(&session_key, user_id.to_string(), self.refresh_ttl_seconds)
            .ignore()
            .sadd(&user_key, session_id.to_string())
            .ignore()
            .expire(&user_key, ttl)
            .ignore()
            .query_async(&mut connection)
            .await?;
        Ok(session_id)
    }

    pub async fn validate_session(
        &self,
        session_id: Uuid,
        user_id: Uuid,
    ) -> Result<bool, AppError> {
        let mut connection = self.redis.clone();
        let session_key = format!("{SESSION_KEY_PREFIX}:{session_id}");
        let subject: Option<String> = connection.get(session_key).await?;
        Ok(subject.is_some_and(|stored_user_id| stored_user_id == user_id.to_string()))
    }

    pub async fn revoke_session(&self, session_id: Uuid) -> Result<(), AppError> {
        let mut connection = self.redis.clone();
        let session_key = format!("{SESSION_KEY_PREFIX}:{session_id}");
        let user_id: Option<String> = connection.get(&session_key).await?;

        let mut pipeline = redis::pipe();
        pipeline.atomic().del(&session_key).ignore();
        if let Some(user_id) = user_id {
            let user_key = format!("{USER_SESSIONS_KEY_PREFIX}:{user_id}");
            pipeline.srem(user_key, session_id.to_string()).ignore();
        }
        let _: () = pipeline.query_async(&mut connection).await?;
        Ok(())
    }

    /// Revokes every session of a user with a single multi-key DEL.
    pub async fn revoke_all_user_sessions(&self, user_id: Uuid) -> Result<(), AppError> {
        let mut connection = self.redis.clone();
        let user_key = format!("{USER_SESSIONS_KEY_PREFIX}:{user_id}");
        let session_ids: Vec<String> = connection.smembers(&user_key).await?;
        let mut keys: Vec<String> = session_ids
            .iter()
            .map(|session_id| format!("{SESSION_KEY_PREFIX}:{session_id}"))
            .collect();
        keys.push(user_key);
        let _: usize = connection.del(keys).await?;
        Ok(())
    }
}
