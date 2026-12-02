use laravel::model::{BelongsTo, model};
use laravel::time::Timestamp;

#[model]
pub struct Store {
    pub id: i64,
    pub name: String,
    pub city: String,
    #[default]
    #[serde(skip)]
    pub created_at: Timestamp,
}

#[model]
pub struct Part {
    pub id: i64,
    pub store_id: i64,
    pub name: String,
    pub sku: String,
    pub brand: String,
    pub price_cents: i32,
    pub currency: String,
    pub stock: i32,
    #[serde(skip)]
    pub created_at: Timestamp,
    #[serde(skip)]
    pub updated_at: Timestamp,

    #[belongs_to]
    pub store: BelongsTo<Store>,
}

#[model]
pub struct Order {
    pub id: i64,
    pub user_id: i64,
    pub part_id: i64,
    pub quantity: i32,
    pub total_cents: i32,
    pub currency: String,
    pub status: String,
    #[default]
    #[serde(skip)]
    pub created_at: Timestamp,

    #[belongs_to]
    pub part: BelongsTo<Part>,
}
