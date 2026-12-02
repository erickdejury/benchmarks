use laravel::prelude::*;
use serde::Serialize;
use serde_json::{Value, json};

use crate::http::guards::TokenUser;
use crate::models::Order;

#[derive(Serialize)]
pub struct MyOrder {
    id: i64,
    part_id: i64,
    part_name: String,
    quantity: i32,
    total_cents: i32,
    currency: String,
    status: String,
}

pub async fn index(Authenticated(user): Authenticated<TokenUser>) -> laravel::Result<Json<Value>> {
    let orders = Order::query()
        .filter(Order::user_id.eq(user.id))
        .order_by(Order::id.desc())
        .limit(20)
        .with(Order::part)
        .get()
        .await?;

    let data: Vec<MyOrder> = orders
        .into_iter()
        .map(|order| MyOrder {
            id: order.id,
            part_id: order.part_id,
            part_name: order.part.name.clone(),
            quantity: order.quantity,
            total_cents: order.total_cents,
            currency: order.currency,
            status: order.status,
        })
        .collect();

    Ok(Json(json!({ "data": data })))
}
