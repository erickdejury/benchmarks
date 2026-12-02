use laravel::Application;
use laravel::foundation::ApplicationBuilder;
use laravel::http::IntoResponse;
use laravel::prelude::*;
use laravel::validation::InvalidInput;
use serde_json::json;

use crate::http::handlers::orders::InsufficientStock;
use crate::routes;

pub fn configure() -> ApplicationBuilder {
    Application::configure()
        .with_routing(|routing, _| {
            routing.api(routes::api::routes).api_prefix("");
        })
        .with_errors(|errors, _| {
            errors.render(|error: &InvalidInput, _, status| {
                Some((status, Json(json!({ "error": "invalid", "errors": error.errors() }))))
            });
            errors.render(|_: &InsufficientStock, _, status| {
                Some((status, Json(json!({ "error": "insufficient_stock" }))))
            });
            errors.respond(|response, error, _| match error.status() {
                StatusCode::UNAUTHORIZED => {
                    (StatusCode::UNAUTHORIZED, Json(json!({ "error": "unauthorized" }))).into_response()
                }
                StatusCode::NOT_FOUND => {
                    (StatusCode::NOT_FOUND, Json(json!({ "error": "not_found" }))).into_response()
                }
                _ => response,
            });
        })
}

pub fn create() -> Application {
    configure().create()
}
