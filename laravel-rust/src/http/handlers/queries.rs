use laravel::prelude::*;

use crate::models::Part;

#[laravel::query]
pub struct QueryCount {
    #[default = 1]
    n: i64,
}

pub async fn index(Query(query): Query<QueryCount>) -> laravel::Result<Json<Vec<Part>>> {
    let count = query.n.clamp(1, 50);
    let mut parts = Vec::with_capacity(count as usize);

    for _ in 0..count {
        let id = rand::random_range(1..=100_000_i64);
        parts.push(Part::find_or_fail(id).await?);
    }

    Ok(Json(parts))
}
