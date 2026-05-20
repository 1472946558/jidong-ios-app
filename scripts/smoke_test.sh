#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-}"
TEST_PHONE="${TREEHOLE_TEST_PHONE:-13812345678}"
TEST_CODE="${TREEHOLE_TEST_CODE:-}"

if [[ -z "${BASE_URL}" ]]; then
  echo "Usage: $0 https://your-domain"
  exit 1
fi

echo "[1/18] health"
for _ in 1 2 3 4 5; do
  if curl -fsS "${BASE_URL}/health"; then
    break
  fi
  sleep 2
done
echo

echo "[2/18] request code"
REQUEST_CODE_RESPONSE="$(curl -fsS -X POST "${BASE_URL}/api/v1/auth/request-code" \
  -H 'Content-Type: application/json' \
  -d "{\"phone\":\"${TEST_PHONE}\"}")"
printf '%s\n' "${REQUEST_CODE_RESPONSE}"
echo

if [[ -z "${TEST_CODE}" ]]; then
  TEST_CODE="$(printf '%s' "${REQUEST_CODE_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); const hint = parsed.codeHint || ""; const match = hint.match(/(\d{6})/); if (!match) process.exit(1); process.stdout.write(match[1]); });' || true)"
fi

if [[ -z "${TEST_CODE}" ]]; then
  echo "Missing verification code. Set TREEHOLE_TEST_CODE or enable a debug code hint in the request-code response."
  exit 1
fi

echo "[3/18] login"
LOGIN_RESPONSE="$(curl -fsS -X POST "${BASE_URL}/api/v1/auth/login" \
  -H 'Content-Type: application/json' \
  -d "{\"phone\":\"${TEST_PHONE}\",\"code\":\"${TEST_CODE}\"}")"
printf '%s\n' "${LOGIN_RESPONSE}"
echo

TOKEN="$(printf '%s' "${LOGIN_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); if (!parsed.token) process.exit(1); process.stdout.write(parsed.token); });')"

echo "[4/18] bootstrap"
BOOTSTRAP_RESPONSE="$(curl -fsS "${BASE_URL}/api/v1/bootstrap" \
  -H "Authorization: Bearer ${TOKEN}"
)"
printf '%s\n' "${BOOTSTRAP_RESPONSE}"
echo

FOLLOW_USER_ID="$(printf '%s' "${BOOTSTRAP_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); const candidate = (parsed.posts || []).find(post => !post.isFollowingAuthor && !post.isMine) || (parsed.posts || []).find(post => !post.isMine); if (!candidate?.author?.id) process.exit(1); process.stdout.write(candidate.author.id); });')"
CONTACT_USER_ID="$(printf '%s' "${BOOTSTRAP_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); const candidate = (parsed.contacts || [])[0]; if (!candidate?.user?.id) process.exit(1); process.stdout.write(candidate.user.id); });' || true)"

echo "[5/18] feed recommended"
curl -fsS "${BASE_URL}/api/v1/feed/recommended?limit=5" \
  -H "Authorization: Bearer ${TOKEN}"
echo

echo "[6/18] feed latest"
curl -fsS "${BASE_URL}/api/v1/feed/latest?limit=5" \
  -H "Authorization: Bearer ${TOKEN}"
echo

echo "[7/18] feed nearby"
curl -fsS "${BASE_URL}/api/v1/feed/nearby?limit=5" \
  -H "Authorization: Bearer ${TOKEN}"
echo

echo "[8/18] receive one note"
RECEIVED_NOTE_RESPONSE="$(curl -fsS "${BASE_URL}/api/v1/notes/receive" \
  -H "Authorization: Bearer ${TOKEN}"
)"
printf '%s\n' "${RECEIVED_NOTE_RESPONSE}"
echo

RECEIVED_POST_ID="$(printf '%s' "${RECEIVED_NOTE_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); if (!parsed.item?.id) process.exit(1); process.stdout.write(parsed.item.id); });')"

echo "[9/18] received notes inbox"
RECEIVED_NOTES_RESPONSE="$(curl -fsS "${BASE_URL}/api/v1/notes/received" \
  -H "Authorization: Bearer ${TOKEN}"
)"
printf '%s\n' "${RECEIVED_NOTES_RESPONSE}"
echo

printf '%s' "${RECEIVED_NOTES_RESPONSE}" | node -e '
let raw="";
process.stdin.on("data", d => raw += d);
process.stdin.on("end", () => {
  const parsed = JSON.parse(raw);
  const target = process.argv[1];
  const matched = (parsed.items || []).find(entry => entry.post?.id === target);
  if (!matched) process.exit(1);
});' "${RECEIVED_POST_ID}"

echo "[10/18] update profile"
curl -fsS -X PATCH "${BASE_URL}/api/v1/me/profile" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN}" \
  -d '{"displayName":"烟测用户","tagline":"这是一条烟测签名","city":"杭州"}'
echo

echo "[11/18] follow user"
curl -fsS -X POST "${BASE_URL}/api/v1/users/${FOLLOW_USER_ID}/follow" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN}" \
  -d '{}'
echo

if [[ -n "${CONTACT_USER_ID}" ]]; then
  echo "[12/18] update contact nickname"
  curl -fsS -X PUT "${BASE_URL}/api/v1/contacts/${CONTACT_USER_ID}/nickname" \
    -H 'Content-Type: application/json' \
    -H "Authorization: Bearer ${TOKEN}" \
    -d '{"nickname":"烟测备注"}'
  echo

  echo "[13/18] conversation"
  curl -fsS "${BASE_URL}/api/v1/contacts/${CONTACT_USER_ID}/messages" \
    -H "Authorization: Bearer ${TOKEN}"
  echo

  echo "[14/18] send message"
  curl -fsS -X POST "${BASE_URL}/api/v1/contacts/${CONTACT_USER_ID}/messages" \
    -H 'Content-Type: application/json' \
    -H "Authorization: Bearer ${TOKEN}" \
    -d '{"content":"烟测消息成功，说明联系人会话链路正常。"}'
  echo
else
  echo "[12-14/18] skipped contact checks because this account has no mutual contacts yet"
  echo
fi

echo "[15/18] create post"
POST_RESPONSE="$(curl -fsS -X POST "${BASE_URL}/api/v1/posts" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN}" \
  -d '{"content":"这是上线烟测自动创建的一条悸动动态内容，用于验证登录、发帖和互动链路是否正常。","emotion":"confession"}')"
printf '%s\n' "${POST_RESPONSE}"
echo

POST_ID="$(printf '%s' "${POST_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); if (!parsed.item?.id) process.exit(1); process.stdout.write(parsed.item.id); });')"

echo "[16/18] like"
curl -fsS -X POST "${BASE_URL}/api/v1/posts/${POST_ID}/like" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN}" \
  -d '{}'
echo

echo "[17/18] comment"
curl -fsS -X POST "${BASE_URL}/api/v1/posts/${POST_ID}/comments" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN}" \
  -d '{"content":"烟测评论成功，说明评论链路正常。"}'
echo

echo "[18/18] report"
curl -fsS -X POST "${BASE_URL}/api/v1/reports" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN}" \
  -d "{\"postId\":\"${POST_ID}\",\"reason\":\"烟测举报验证\"}"
echo
