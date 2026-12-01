use crate::{Failure, Message, ScanResponse};
use chrono::{DateTime, Days, TimeZone, Utc};
use chrono_tz::America::Los_Angeles;
use reqwest::{Client, StatusCode, header::RETRY_AFTER};
use serde_json::{Value, json};
use std::{env, time::{Duration, Instant}};
use tokio::sync::Mutex;

pub struct Gemini {
    client: Client,
    model: String,
    key: String,
    daily_pause: Mutex<Option<DateTime<Utc>>>,
}

impl Gemini {
    pub fn from_env() -> Result<Self, Box<dyn std::error::Error>> {
        let key = env::var("GEMINI_API_KEY").map_err(|_| "GEMINI_API_KEY is required")?;
        if key.trim().is_empty() {
            return Err("GEMINI_API_KEY is required".into());
        }
        let model = env::var("GEMINI_MODEL").unwrap_or_else(|_| "gemini-3.5-flash-lite".into());
        if model.is_empty() || !model.bytes().all(|c| c.is_ascii_alphanumeric() || b"-._".contains(&c)) {
            return Err("Invalid GEMINI_MODEL".into());
        }
        Ok(Self {
            client: Client::builder().timeout(Duration::from_secs(20)).build()?,
            model,
            key,
            daily_pause: Mutex::new(None),
        })
    }

    pub async fn scan(&self, jpeg: &str) -> Result<ScanResponse, Failure> {
        let result = self.generate(json!({
            "contents": [{"parts": [
                {"text": "List visible foods and estimate grams independently. Use concise English food names. Include at most eight items. For Thai dishes prefer names such as Cooked jasmine rice, Stir-fried basil chicken, and Fried egg when applicable. Return an empty list if no food is visible."},
                {"inlineData": {"mimeType": "image/jpeg", "data": jpeg}}
            ]}],
            "generationConfig": {
                "temperature": 0.2,
                "maxOutputTokens": 768,
                "responseMimeType": "application/json",
                "responseJsonSchema": {
                    "type":"object",
                    "properties": {"items": {"type":"array","items":{
                        "type":"object",
                        "properties":{"name":{"type":"string"},"grams":{"type":"number"}},
                        "required":["name","grams"]
                    }}},
                    "required":["items"]
                }
            }
        })).await?;
        serde_json::from_str(&result).map_err(|_| Failure::Upstream)
    }

    pub async fn coach(&self, messages: &[Message]) -> Result<String, Failure> {
        let contents = messages.iter().map(|message| json!({
            "role": message.role.api_value(), "parts": [{"text": message.text}],
        })).collect::<Vec<_>>();
        let response = self.generate(json!({
            "systemInstruction": {"parts": [{"text": "You are NubCal's workout and nutrition coach. Offer concise general wellness ideas in the user's language. Respect dietary restrictions the user explicitly mentions. If medical or injury advice is requested, recommend professional guidance. Do not prescribe diets or extreme calorie restriction."}]},
            "contents": contents,
            "generationConfig": {"maxOutputTokens": 700}
        })).await?;
        Ok(response.chars().take(3500).collect())
    }

    async fn generate(&self, body: Value) -> Result<String, Failure> {
        let url = format!("https://generativelanguage.googleapis.com/v1beta/models/{}:generateContent", self.model);
        let started = Instant::now();
        for attempt in 0..=1 {
            if self.daily_pause.lock().await.as_ref().is_some_and(|end| end > &Utc::now()) {
                return Err(Failure::Quota);
            }
            let response = self.client.post(&url).header("x-goog-api-key", &self.key)
                .json(&body).send().await.map_err(|_| Failure::Upstream)?;
            let status = response.status();
            let retry = response.headers().get(RETRY_AFTER).and_then(|v| v.to_str().ok())
                .and_then(|v| v.parse::<u64>().ok()).map(Duration::from_secs);
            let payload: Value = response.json().await.unwrap_or(Value::Null);
            eprintln!(
                "gemini status={} latency_ms={} input_tokens={} output_tokens={} thinking_tokens={}",
                status.as_u16(),
                started.elapsed().as_millis(),
                token_count(&payload, "promptTokenCount"),
                token_count(&payload, "candidatesTokenCount"),
                token_count(&payload, "thoughtsTokenCount"),
            );
            if status == StatusCode::TOO_MANY_REQUESTS {
                if is_daily_quota(&payload) {
                    *self.daily_pause.lock().await = next_daily_reset(Utc::now());
                    return Err(Failure::Quota);
                }
                if let Some(delay) = retry.or_else(|| retry_info(&payload))
                    .filter(|delay| attempt == 0 && *delay <= Duration::from_secs(2)) {
                    tokio::time::sleep(delay).await;
                    continue;
                }
                return Err(Failure::Quota);
            }
            if !status.is_success() {
                return Err(Failure::Upstream);
            }
            let parts = payload["candidates"][0]["content"]["parts"].as_array().ok_or(Failure::Upstream)?;
            let text = parts.iter().filter(|part| part["thought"].as_bool() != Some(true))
                .filter_map(|part| part["text"].as_str()).collect::<String>();
            if text.trim().is_empty() {
                return Err(Failure::Upstream);
            }
            return Ok(text.trim().into());
        }
        Err(Failure::Quota)
    }
}

fn token_count(payload: &Value, name: &str) -> u64 {
    payload["usageMetadata"][name].as_u64().unwrap_or_default()
}

fn retry_info(payload: &Value) -> Option<Duration> {
    let details = payload["error"]["details"].as_array()?;
    details.iter()
        .filter_map(|detail| detail["retryDelay"].as_str()?.strip_suffix('s'))
        .filter_map(|seconds| seconds.parse::<f64>().ok())
        .find_map(|seconds| Duration::try_from_secs_f64(seconds).ok())
}

fn is_daily_quota(payload: &Value) -> bool {
    let details = payload["error"]["details"].as_array();
    details.into_iter().flatten().any(|detail| {
        detail["violations"].as_array().into_iter().flatten().any(|violation| {
            violation["quotaId"].as_str().is_some_and(|id| id.to_ascii_lowercase().contains("perday"))
        })
    })
}

fn next_daily_reset(now: DateTime<Utc>) -> Option<DateTime<Utc>> {
    let tomorrow = now.with_timezone(&Los_Angeles).date_naive().checked_add_days(Days::new(1))?;
    let midnight = tomorrow.and_hms_opt(0, 0, 0)?;
    Los_Angeles.from_local_datetime(&midnight).single().map(|date| date.with_timezone(&Utc))
}
