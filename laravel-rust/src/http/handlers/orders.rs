use laravel::db;
use laravel::model::{create, update};
use laravel::prelude::*;

use crate::http::guards::TokenUser;
use crate::models::{Order, Part};

#[derive(Debug, thiserror::Error, laravel::errors::Status)]
#[error("insufficient_stock")]
#[status(409)]
pub struct InsufficientStock;

#[laravel::input]
#[validate(authenticated)]
pub struct NewOrder {
    #[validate(required, min_value(1))]
    pub part_id: i64,
    #[validate(required, min_value(1), max_value(10))]
    pub quantity: i32,
}

pub async fn store(
    Authenticated(user): Authenticated<TokenUser>,
    Valid(input): Valid<NewOrder>,
) -> laravel::Result<(StatusCode, Json<Order>)> {
    let order = db::transaction(async |_| {
        let mut part = Part::query()
            .filter(Part::id.eq(input.part_id))
            .lock_for_update()
            .first_or_fail()
            .await?;

        if part.stock < input.quantity {
            return Err(InsufficientStock.into());
        }

        update!(part { stock -= input.quantity }).await?;

        create!(Order {
            user_id: user.id,
            part_id: part.id,
            quantity: input.quantity,
            total_cents: part.price_cents * input.quantity,
            currency: &part.currency,
            status: "placed",
        })
        .await
    })
    .await?;

    Ok((StatusCode::CREATED, Json(order)))
}
