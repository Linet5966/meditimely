# Timely Meditimely — n8n Automation Setup Guide

All 10 importable workflow JSON files live in [`n8n/workflows/`](workflows/).

## 1. Docker Hosting Quickstart
```bash
docker run -d --name meditimely-n8n \
  -p 5678:5678 \
  -e N8N_ENCRYPTION_KEY="your-random-32-char-secret" \
  -e SUPABASE_URL="https://your-project.supabase.co" \
  -e SUPABASE_SERVICE_ROLE_KEY="eyJ..." \
  -e CLERK_JWKS_URL="https://your-clerk-domain.clerk.accounts.dev/.well-known/jwks.json" \
  -e CLERK_WEBHOOK_SIGNING_SECRET="whsec_..." \
  -e FCM_PROJECT_ID="your-firebase-project-id" \
  -e LLM_API_URL="https://api.openai.com/v1/chat/completions" \
  -e LLM_API_KEY="sk-..." \
  -e LLM_MODEL="gpt-4o-mini" \
  -e SMTP_FROM_EMAIL="care@yourdomain.com" \
  -e ERROR_ALERT_WEBHOOK_URL="https://hooks.slack.com/services/..." \
  -v n8n_data:/home/node/.n8n \
  docker.n8n.io/n8nio/n8n:latest
```

## 2. Credentials to Configure in n8n UI
1. **Google OAuth2 API** (`googleOAuth2Api`) with `https://www.googleapis.com/auth/firebase.messaging` scope for FCM v1 HTTP API.
2. **SMTP** credential for `emailSend` nodes (caregiver alerts & weekly summaries).
3. **Clerk Webhook**: Point Clerk Dashboard → Webhooks → `user.deleted` to `https://n8n.yourdomain.com/webhook/account-cleanup`.

## 3. Sample Webhook Request / Response Payloads

### `POST /webhook/dose-action`
Request (`Authorization: Bearer <clerk_jwt>`):
```json
{
  "medication_id": "8e10a1a2-7b4d-4c8f-a111-1234567890ab",
  "scheduled_at": "2026-11-26T08:00:00Z",
  "acted_at": "2026-11-26T08:03:00Z",
  "action": "taken"
}
```
Response:
```json
{
  "ok": true,
  "status": "taken",
  "animation_state": "celebrate"
}
```

### `POST /webhook/helper-chat`
Request (`Authorization: Bearer <clerk_jwt>`):
```json
{
  "message": "I feel nervous before my clinic visit tomorrow.",
  "helper_name": "Nuru",
  "language": "en",
  "discreet_mode": false,
  "history": []
}
```
Response:
```json
{
  "reply": "It is completely natural to feel nervous. Writing down one or two questions beforehand can help—and I am proud of you for going!",
  "animation_state": "encourage"
}
```

## 4. Verification Test Checklist
- [ ] **Invalid/Expired Clerk JWT**: Call `/webhook/dose-action` without a valid Bearer token → returns `401 Unauthorized`.
- [ ] **Missed Dose Escalation**: Wait 30 min after scheduled time with no `taken` log → gentle follow-up push sent; wait 60 min → consented caregiver notified with zero diagnosis text.
- [ ] **Timezone & Quiet Hours**: User in `Africa/Nairobi` (`UTC+3`) with quiet hours `22:00–06:30` receives no non-urgent pushes overnight.
- [ ] **Duplicate Prevention**: Re-running Workflow 01 within the same minute skips slots already present in `notification_dispatch_log`.
- [ ] **Discreet Mode**: User with `discreet_mode = true` (default for HIV/ART) receives `"Time for your routine."` with zero medication or condition names.
