mod gemini;

use axum::{
    Json, Router,
    extract::{DefaultBodyLimit, State},
    http::StatusCode,
    response::{IntoResponse, Response},
    routing::{get, post},
};
use base64::{Engine as _, engine::general_purpose::STANDARD};
use gemini::Gemini;
use serde::{Deserialize, Serialize};
use serde_json::json;
use std::{env, sync::Arc};
use tokio::{net::TcpListener, sync::Semaphore};

#[derive(Clone)]
struct App {
    gemini: Option<Arc<Gemini>>,
    capacity: Arc<Semaphore>,
}

#[derive(Debug)]
pub enum Failure {
    Invalid,
    Busy,
    Quota,
    Upstream,
}

impl IntoResponse for Failure {
    fn into_response(self) -> Response {
        let (status, code) = match self {
            Self::Invalid => (StatusCode::BAD_REQUEST, "invalid_input"),
            Self::Busy => (StatusCode::SERVICE_UNAVAILABLE, "busy"),
            Self::Quota => (StatusCode::TOO_MANY_REQUESTS, "quota_reached"),
            Self::Upstream => (StatusCode::BAD_GATEWAY, "ai_unavailable"),
        };
        (status, Json(json!({ "error": code }))).into_response()
    }
}

#[derive(Deserialize)]
struct ScanRequest {
    image: String,
}

#[derive(Serialize, Deserialize)]
pub struct FoodEstimate {
    name: String,
    grams: f64,
}

#[derive(Serialize, Deserialize)]
pub struct ScanResponse {
    items: Vec<FoodEstimate>,
}

#[derive(Deserialize)]
struct CoachRequest {
    messages: Vec<Message>,
}

#[derive(Deserialize)]
pub struct Message {
    role: Role,
    text: String,
}

#[derive(Deserialize, PartialEq)]
#[serde(rename_all = "lowercase")]
enum Role {
    User,
    Model,
}

impl Role {
    pub fn api_value(&self) -> &'static str {
        match self {
            Self::User => "user",
            Self::Model => "model",
        }
    }
}

const MAX_JPEG_BYTES: usize = 2 * 1024 * 1024;

fn routes(app: App) -> Router {
    Router::new()
        .route("/health", get(|| async { Json(json!({ "ok": true })) }))
        .route("/meal-scan", post(scan))
        .route("/coach", post(coach))
        .layer(DefaultBodyLimit::max(MAX_JPEG_BYTES.div_ceil(3) * 4 + 128))
        .with_state(app)
}

async fn scan(
    State(app): State<App>,
    Json(request): Json<ScanRequest>,
) -> Result<Json<ScanResponse>, Failure> {
    let jpeg = STANDARD.decode(&request.image).map_err(|_| Failure::Invalid)?;
    if jpeg.len() > MAX_JPEG_BYTES
        || !jpeg.starts_with(&[0xff, 0xd8, 0xff])
        || !jpeg.ends_with(&[0xff, 0xd9])
    {
        return Err(Failure::Invalid);
    }
    let _permit = app.capacity.try_acquire().map_err(|_| Failure::Busy)?;
    let result = match app.gemini {
        Some(gemini) => gemini.scan(&request.image).await?,
        None => ScanResponse {
            items: vec![
                FoodEstimate { name: "Cooked jasmine rice".into(), grams: 150.0 },
                FoodEstimate { name: "Stir-fried basil chicken".into(), grams: 110.0 },
            ],
        },
    };
    if result.items.is_empty()
        || result.items.len() > 8
        || result.items.iter().any(|item| {
            item.name.trim().is_empty()
                || item.name.chars().count() > 100
                || !(item.grams > 0.0 && item.grams <= 5000.0)
        })
    {
        return Err(Failure::Upstream);
    }
    Ok(Json(result))
}

async fn coach(
    State(app): State<App>,
    Json(request): Json<CoachRequest>,
) -> Result<Json<serde_json::Value>, Failure> {
    let messages = request.messages;
    if messages.is_empty()
        || messages.len() > 7
        || messages.last().is_none_or(|message| message.role != Role::User)
        || messages.iter().enumerate().any(|(index, message)| {
            let expected = if index % 2 == 0 { Role::User } else { Role::Model };
            let max = if expected == Role::User { 1000 } else { 3500 };
            message.role != expected
                || message.text.trim().is_empty()
                || message.text.chars().count() > max
        })
    {
        return Err(Failure::Invalid);
    }
    let _permit = app.capacity.try_acquire().map_err(|_| Failure::Busy)?;
    let text = match app.gemini {
        Some(gemini) => gemini.coach(&messages).await?,
        None => "Sample reply: Try a walk at a comfortable pace, or ask for a simple meal idea.".into(),
    };
    Ok(Json(json!({ "text": text })))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mode = env::var("NUBCAL_AI_MODE").unwrap_or_else(|_| "fixture".into());
    let gemini = match mode.as_str() {
        "fixture" => None,
        "gemini" => Some(Arc::new(Gemini::from_env()?)),
        _ => return Err("NUBCAL_AI_MODE must be fixture or gemini".into()),
    };
    let port = env::var("NUBCAL_PORT")
        .ok().map(|port| port.parse::<u16>()).transpose()?.unwrap_or(8787);
    let listener = TcpListener::bind((std::net::Ipv4Addr::LOCALHOST, port)).await?;
    eprintln!("NubCal API listening on {} ({mode} mode)", listener.local_addr()?);
    axum::serve(listener, routes(App { gemini, capacity: Arc::new(Semaphore::new(2)) }))
        .with_graceful_shutdown(async { let _ = tokio::signal::ctrl_c().await; })
        .await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::{body::Body, http::Request};
    use tower::ServiceExt;

    fn fixture() -> Router {
        routes(App { gemini: None, capacity: Arc::new(Semaphore::new(2)) })
    }

    #[tokio::test]
    async fn fixture_coach_and_invalid_photo() {
        for (path, payload, expected) in [
            ("/coach", json!({"messages":[{"role":"user","text":"A brief workout"}]}), StatusCode::OK),
            ("/coach", json!({"messages":[{"role":"model","text":"Invalid history"}]}), StatusCode::BAD_REQUEST),
            ("/meal-scan", json!({"image":"bm90IGFuIGltYWdl"}), StatusCode::BAD_REQUEST),
        ] {
            let request = Request::post(path)
                .header("content-type", "application/json")
                .body(Body::from(payload.to_string())).unwrap();
            assert_eq!(fixture().oneshot(request).await.unwrap().status(), expected);
        }
    }
}
