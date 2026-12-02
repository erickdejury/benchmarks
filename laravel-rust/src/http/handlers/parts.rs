use laravel::prelude::*;
use serde_json::{Value, json};

use crate::models::Part;

#[laravel::query]
pub struct PartFilters {
    brand: String,
    #[default = 1]
    #[validate(min_value(1))]
    page: u64,
}

pub async fn index(Query(filters): Query<PartFilters>) -> laravel::Result<Json<Value>> {
    let parts = Part::query()
        .filter(Part::brand.eq(&filters.brand))
        .order_by(Part::id.desc())
        .for_page(filters.page, 20)
        .with(Part::store)
        .get()
        .await?;

    Ok(Json(json!({ "page": filters.page, "data": parts })))
}

pub async fn show(part: Part) -> Json<Part> {
    Json(part)
}
