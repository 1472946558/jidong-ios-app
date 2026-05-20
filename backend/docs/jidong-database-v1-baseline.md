# Jidong Database V1 Baseline

## Conclusion

The backend should keep the existing Flyway-backed schema working, while moving the product language toward the target MVP table set.

Do not rename working tables in the first pass. Use three buckets:

- `direct reuse`: existing table can keep serving the same domain
- `compatibility mapping`: existing table can serve the target capability, but naming differs
- `new table`: target capability is missing and should be added with the target name

## Target MVP Table Set

Recommended first-version core tables:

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

## Current Flyway Reality

Current migrations already define these main tables:

- `users`
- `verification_codes`
- `sessions`
- `posts`
- `post_comments`
- `post_likes`
- `user_follows`
- `notifications`
- `reports`
- `direct_messages`
- `contact_nicknames`
- `user_blocks`
- `user_status_flags`
- `note_receipts`
- `membership_plans`
- `membership_orders`
- `user_memberships`
- `help_posts`
- `help_post_comments`
- `help_post_reports`
- `auth_credentials` via `users` column expansion
- `user_client_contexts`
- `user_daily_usage_counters`
- `clone_profiles`
- `clone_notes`
- `clone_note_receipts`
- `clone_note_comments`
- `feedback_submissions`

## Table Mapping

### Direct Reuse

| Target | Current | Rule |
|---|---|---|
| `users` | `users` | Keep as the account root table. |
| `posts` | `posts` | Keep as plaza content root table. |
| `post_likes` | `post_likes` | Keep as-is. |
| `reports` | `reports` | Keep for post/user/message reporting, but widen target fields later. |

### Compatibility Mapping

| Target | Current | Gap |
|---|---|---|
| `user_profiles` | `users` | Current profile fields live in `users`; split later when auth/profile boundaries harden. |
| `whispers` | `posts` or `clone_notes` or future dedicated table | Current repo has no true whisper delivery table; do not overload long term. |
| `whisper_receipts` | `note_receipts` | Similar receipt shape exists, but the current semantic is closer to received notes than one-shot whisper delivery. |
| `chat_messages` | `direct_messages` | Existing private-message payloads can map here during transition. |
| `blocks` | `user_blocks` | Naming differs only. |
| `help_tickets` | `help_posts` and `feedback_submissions` | Current help domain is split between public help posts and feedback queue. |
| `device_tokens` | `user_client_contexts.push_token` | Token storage exists, but needs normalization into one row per device. |
| `subscriptions` | `membership_orders` and `user_memberships` | Current membership tables cover entitlement and purchase state, but not App Store receipt verification shape. |

### New Tables

These are missing as first-class tables and should be added with target naming when their feature starts:

- `topics`
- `post_media`
- `favorites`
- `whispers`
- `chat_threads`
- `prompt_templates`
- `device_tokens`
- `subscriptions`

## Recommended V1 Table Definitions

### `users`

Keep account and auth identity here:

- `id`
- `account`
- `phone`
- `email`
- `password_hash`
- `status`
- `created_at`
- `updated_at`
- `last_login_at`

Rule:

- long-term profile fields should leave `users`
- auth-only fields stay here

### `user_profiles`

Extract display-layer profile fields here when profile module stabilizes:

- `user_id`
- `nickname`
- `avatar`
- `gender`
- `birthday`
- `city`
- `bio`
- `profile_tags`
- `created_at`
- `updated_at`

Current source:

- `users.display_name`
- `users.avatar_url`
- `users.gender`
- `users.city`
- `users.tagline`
- `users.profile_tags`

### `topics`

Add before plaza category work starts:

- `id`
- `name`
- `sort_order`
- `enabled`
- `created_at`
- `updated_at`

### `posts`

Current `posts` should move toward:

- `id`
- `user_id`
- `topic_id`
- `content`
- `visibility`
- `city_code`
- `status`
- `created_at`
- `updated_at`
- `deleted_at`

Current gaps:

- no `topic_id`
- no `visibility`
- `city` field is free-text instead of normalized `city_code`
- media moved elsewhere

### `post_media`

Add when image/video posting becomes real:

- `id`
- `post_id`
- `url`
- `media_type`
- `sort_order`
- `created_at`

### `favorites`

Add as polymorphic favorite storage:

- `id`
- `user_id`
- `target_type`
- `target_id`
- `created_at`

### `whispers`

Use a dedicated table instead of overloading `posts` or `clone_notes`:

- `id`
- `sender_id`
- `content`
- `status`
- `is_anonymous`
- `created_at`

Status suggestion:

- `queued`
- `delivered`
- `expired`
- `blocked`

### `whisper_receipts`

- `id`
- `whisper_id`
- `receiver_id`
- `received_at`

Rule:

- enforce one receiver receipt per whisper if product remains one-to-one delivery

### `chat_threads`

Add before thread list UI is wired to backend:

- `id`
- `type`
- `user_a`
- `user_b`
- `last_message_at`
- `status`
- `created_at`
- `updated_at`

### `chat_messages`

Current `direct_messages` can migrate toward:

- `id`
- `thread_id`
- `sender_id`
- `content`
- `msg_type`
- `status`
- `created_at`

Status suggestion:

- `sent`
- `delivered`
- `read`
- `recalled`

### `prompt_templates`

- `id`
- `category`
- `title`
- `content`
- `enabled`
- `sort_order`
- `created_at`
- `updated_at`

### `help_tickets`

For private support and feedback:

- `id`
- `user_id`
- `type`
- `content`
- `status`
- `created_at`
- `updated_at`

Rule:

- keep `help_posts` for public ask-for-help content
- keep `help_tickets` for private support and complaint flows

### `reports`

Current `reports` should evolve toward:

- `id`
- `reporter_id`
- `target_type`
- `target_id`
- `reason_code`
- `detail`
- `status`
- `created_at`
- `updated_at`

Current gap:

- current schema is still post-centric

### `blocks`

Current `user_blocks` is already close. Long-term target:

- `id`
- `user_id`
- `blocked_user_id`
- `created_at`

### `device_tokens`

Normalize push-device state out of `user_client_contexts`:

- `id`
- `user_id`
- `apns_token`
- `device_id`
- `enabled`
- `created_at`
- `updated_at`

### `subscriptions`

Use as the receipt-verification source of truth:

- `id`
- `user_id`
- `product_id`
- `platform`
- `status`
- `original_transaction_id`
- `expires_at`
- `created_at`
- `updated_at`

Rule:

- `membership_plans` remains a product catalog table
- `subscriptions` becomes the verified platform entitlement ledger

## Migration Order

Do not do one big DDL rewrite. Use this order:

1. Freeze `backend/openapi/jidong-api-v1-draft.yaml`.
2. Keep current tables serving current iOS demo flow.
3. Add missing tables only for the feature currently entering implementation.
4. Introduce compatibility reads where current and target names differ.
5. Backfill and cut over module by module.
6. Rename or archive old tables only after the app and API no longer depend on them.

## What Not To Change

- Do not rename `users`, `posts`, `direct_messages`, or `membership_*` just for naming consistency.
- Do not collapse public help, private feedback, whisper, and chat into one generic message table.
- Do not write production passwords, root credentials, or receipt secrets into schema docs or migrations.
