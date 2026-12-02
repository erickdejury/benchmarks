use laravel::auth::Authenticate;
use laravel::prelude::*;
use serde_json::json;

use crate::http::guards::JwtTokens;
use crate::http::handlers::{broadcasts, my_orders, orders, parts, queries};

pub fn routes(route: &mut Router) {
    route.get("/health", async || Json(json!({ "status": "ok" })));
    route.get("/parts", parts::index);
    route.get("/parts/{part}", parts::show);
    route.get("/queries", queries::index);
    route.post("/broadcast", broadcasts::store);

    route.middleware(Authenticate::via::<JwtTokens>()).group(|route| {
        route.post("/orders", orders::store);
        route.get("/me/orders", my_orders::index);
    });

    route.fallback(async || laravel::abort(404));
}
