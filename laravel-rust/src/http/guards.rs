use jsonwebtoken::{Algorithm, DecodingKey, Validation, decode};
use laravel::auth::{Authenticatable, RequestGuard};
use laravel::config::Section;
use laravel::container::singleton;
use laravel::hash::PasswordHash;
use laravel::prelude::*;
use serde::Deserialize;

use crate::config::services::Jwt;

/// The user a valid bearer token names. The signed token is the identity, so no row is loaded...
#[derive(Clone, Debug)]
pub struct TokenUser {
    pub id: i64,
}

impl Authenticatable for TokenUser {
    type Id = i64;

    fn auth_id(&self) -> i64 {
        self.id
    }

    fn auth_password(&self) -> Option<&PasswordHash> {
        None
    }

    fn remember_token(&self) -> Option<&str> {
        None
    }
}

pub struct JwtTokens {
    key: DecodingKey,
    validation: Validation,
}

#[singleton]
async fn jwt_tokens(config: Section<Jwt>) -> laravel::Result<JwtTokens> {
    Ok(JwtTokens {
        key: DecodingKey::from_secret(config.secret.as_bytes()),
        validation: Validation::new(Algorithm::HS256),
    })
}

#[derive(Deserialize)]
#[serde(untagged)]
enum Subject {
    Number(i64),
    Text(String),
}

#[derive(Deserialize)]
struct Claims {
    sub: Subject,
}

impl RequestGuard for JwtTokens {
    type User = TokenUser;

    async fn user(&self, request: &Request) -> laravel::Result<Option<TokenUser>> {
        let Some(token) = request.bearer_token() else {
            return Ok(None);
        };
        let Ok(data) = decode::<Claims>(token, &self.key, &self.validation) else {
            return Ok(None);
        };

        let id = match data.claims.sub {
            Subject::Number(id) => Some(id),
            Subject::Text(text) => text.parse().ok(),
        };

        Ok(id.map(|id| TokenUser { id }))
    }
}
