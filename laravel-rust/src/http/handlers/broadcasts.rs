use laravel::broadcast;
use laravel::prelude::*;
use serde_json::json;

#[laravel::input]
#[validate(anyone)]
pub struct Ping {
    #[validate(required)]
    pub t: f64,
}

pub async fn store(Valid(ping): Valid<Ping>) -> laravel::Result<StatusCode> {
    broadcast::public("bench").send_now("ping", json!({ "t": ping.t })).await?;

    Ok(StatusCode::ACCEPTED)
}
