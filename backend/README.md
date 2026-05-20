# Jidong Backend Baseline

## Conclusion

Backend stack is fixed to `Java 21 + Spring Boot 3.x`.

The right next step is not a blind rewrite. The repo already has a working Spring Boot service with Flyway migrations and local deployment. The current gap is architectural shape:

- current: single `controller + service + payloads` layout
- target: modular monolith with OpenAPI-first contract and production HTTPS deployment

## Current State

### Implemented stack

- `Java 21`
- `Spring Boot 3.5`
- `Spring Web`
- `Spring JDBC`
- `Flyway`
- `MySQL 8`
- Dockerized local deployment

### Current package layout

```text
backend/src/main/java/com/openclaw/jidong/
├─ JidongApplication.java
├─ config/
├─ controller/
├─ model/
├─ service/
└─ task/
```

### Current runtime

- app port: `8787`
- local database: `treehole`
- current reverse proxy in repo: `Caddy`
- API prefix: `/api/v1`

This means the repo is already on the Java path, but it is not yet in the target shape you want for long-term delivery.

## Target Architecture

### Technical decision

- language: `Java 21`
- framework: `Spring Boot 3.x`
- auth: `Spring Security + JWT`
- database: `MySQL`
- cache and async assist: `Redis`
- reverse proxy: `Nginx`
- contract: `OpenAPI 3.1`
- deployment style: `modular monolith`, not microservices

### Why modular monolith

- single known server IP
- project still in early product iteration
- iOS and backend need fast alignment more than service governance
- moderation, chat, and subscription logic are tightly coupled and easier to iterate in one codebase first

## Target Module Split

Recommended package boundary:

```text
backend/src/main/java/com/openclaw/jidong/
├─ auth/
├─ user/
├─ plaza/
├─ whisper/
├─ chat/
├─ phrases/
├─ help/
├─ membership/
├─ moderation/
├─ admin/
├─ shared/
└─ infrastructure/
```

### Module responsibilities

- `auth`: register, login, JWT issue/refresh, logout, device sessions
- `user`: profile, avatar, city, settings, blacklist
- `plaza`: topics, posts, media, likes, favorites, feed/detail
- `whisper`: send one, pick one, receipt records, anonymous routing
- `chat`: threads, messages, unread counts, report/block controls
- `phrases`: prompt templates, categories, favorites
- `help`: feedback, support tickets, in-app help center
- `membership`: products, subscription verification, entitlement state
- `moderation`: sensitive words, reports, review queue, abuse controls
- `admin`: operations dashboard, moderation handling, bans, data panels

## Current-to-Target Mapping

### Current code reality

- `controller/ApiController.java` is a large transport entrypoint
- `service/JidongService.java` currently carries most domain logic
- `model/ApiPayloads.java` currently carries most request/response DTOs

### Migration rule

Do not rewrite everything at once.

Refactor in this order:

1. freeze API contract in OpenAPI
2. split DTOs by module
3. split service logic by module
4. add Spring Security and JWT filter chain
5. move session-based auth to token-based auth
6. add Redis-backed hot-path caching and rate-limit assist
7. introduce admin module and moderation workflows

## Domain and API Base

### Domain plan

- API: `https://del.social.meteor-x.com/api/v1`
- privacy: `https://del.social.meteor-x.com/legal/privacy`
- terms: `https://del.social.meteor-x.com/legal/terms`
- support: `https://del.social.meteor-x.com/support`
- admin: `https://del.social.meteor-x.com/admin`

### Source of truth

OpenAPI contract draft lives at:

`backend/openapi/jidong-api-v1-draft.yaml`

Database baseline and mapping notes live at:

`backend/docs/jidong-database-v1-baseline.md`

Production config templates live at:

- `backend/src/main/resources/application-prod.yml`
- `deploy/nginx/del.social.meteor-x.com.conf`

That file should become the shared source of truth for:

- Java controller signatures
- Swift request/response models
- mock server and smoke tests
- future admin integration

## Data Model Baseline

The current Flyway schema already covers part of the domain, but naming does not yet fully match the target product language.

### Current tables already present in migrations

- `users`
- `sessions`
- `verification_codes`
- `posts`
- `post_comments`
- `post_likes`
- `user_follows`
- `notifications`
- `reports`
- `note_receipts`
- `direct_messages`
- `contact_nicknames`
- `user_blocks`
- `help_posts`
- `memberships`
- `auth_credentials`
- `clone_spaces`
- `clone_note_receipts`
- `clone_note_comments`
- `feedback_submissions`

### Target MVP table set

- `users`
- `user_profiles`
- `topics`
- `posts`
- `post_media`
- `post_likes`
- `favorites`
- `whispers`
- `whisper_receipts`
- `chat_threads`
- `chat_messages`
- `prompt_templates`
- `help_tickets`
- `reports`
- `blocks`
- `device_tokens`
- `subscriptions`

### Practical rule

Do not rename existing tables just for aesthetics in the first pass.

Use this approach:

- preserve working tables that already back iOS
- add missing tables with target naming when new capability starts
- only do destructive renames after API and app behavior are stable

## Security Baseline

### Required production direction

- `Spring Security`
- `JWT bearer token`
- password hash storage, never plain password
- role separation for user/admin
- device session tracking
- rate limiting on auth, post, comment, and chat

### Current gap

The repo is still closer to app-session style auth than to a formal Spring Security resource server design. This is acceptable for local iteration, but it is not the production target.

## Deployment Baseline

### Recommended production topology

```text
iOS App
  ->
Nginx (80/443, HTTPS, reverse proxy)
  ->
Spring Boot API (8080)
  ->
MySQL / Redis / Object Storage / APNs / Worker
```

### Recommended runtime rules

- external entry: `Nginx`
- internal app port: `8080`
- API mounted at `/api/`
- logs split between Nginx and application
- MySQL daily backup
- secrets stay out of git

### Current repo mismatch

The repo currently uses:

- `Caddy` instead of `Nginx`
- `8787` instead of `8080`
- direct app reverse-proxy without split static/legal/admin planning

This is acceptable for current local delivery, but the next deployment pass should converge to the Nginx layout above.

## Immediate Next Actions

1. Keep the current Spring Boot app running as the backend carrier.
2. Use the OpenAPI draft to align endpoint naming with iOS and admin.
3. Introduce `Spring Security + JWT` before expanding private chat and subscriptions.
4. Add `application-prod.example.yml` once production env vars are finalized.
5. When server deployment starts, replace repo Caddy assumptions with Nginx and HTTPS certificate automation.

## What Not To Change Yet

- do not break currently working iOS-linked endpoints just to rename modules
- do not split microservices
- do not move secrets into repo config
- do not rename Flyway history tables without a migration plan
