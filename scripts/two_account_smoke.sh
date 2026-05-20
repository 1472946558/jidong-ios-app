#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-}"
PHONE_A="${TREEHOLE_PHONE_A:-13800001234}"
PHONE_B="${TREEHOLE_PHONE_B:-13800005678}"
CODE_A="${TREEHOLE_CODE_A:-${TREEHOLE_TEST_CODE:-}}"
CODE_B="${TREEHOLE_CODE_B:-${TREEHOLE_TEST_CODE:-}}"
UNIQUE_MARKER="双端联调-$(date +%s)"

if [[ -z "${BASE_URL}" ]]; then
  echo "Usage: $0 https://your-domain"
  exit 1
fi

request_code() {
  local phone="$1"
  curl -fsS -X POST "${BASE_URL}/api/v1/auth/request-code" \
    -H 'Content-Type: application/json' \
    -d "{\"phone\":\"${phone}\"}"
}

extract_code() {
  node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); const hint = parsed.codeHint || ""; const match = hint.match(/(\d{6})/); if (!match) process.exit(1); process.stdout.write(match[1]); });'
}

login_phone() {
  local phone="$1"
  local code="$2"
  curl -fsS -X POST "${BASE_URL}/api/v1/auth/login" \
    -H 'Content-Type: application/json' \
    -d "{\"phone\":\"${phone}\",\"code\":\"${code}\"}"
}

extract_token() {
  node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); if (!parsed.token) process.exit(1); process.stdout.write(parsed.token); });'
}

echo "[1/9] request code for A: ${PHONE_A}"
RESPONSE_A="$(request_code "${PHONE_A}")"
printf '%s\n' "${RESPONSE_A}"
if [[ -z "${CODE_A}" ]]; then
  CODE_A="$(printf '%s' "${RESPONSE_A}" | extract_code)"
fi
echo

echo "[2/9] login A"
LOGIN_A="$(login_phone "${PHONE_A}" "${CODE_A}")"
printf '%s\n' "${LOGIN_A}"
TOKEN_A="$(printf '%s' "${LOGIN_A}" | extract_token)"
echo

echo "[3/9] request code for B: ${PHONE_B}"
RESPONSE_B="$(request_code "${PHONE_B}")"
printf '%s\n' "${RESPONSE_B}"
if [[ -z "${CODE_B}" ]]; then
  CODE_B="$(printf '%s' "${RESPONSE_B}" | extract_code)"
fi
echo

echo "[4/9] login B"
LOGIN_B="$(login_phone "${PHONE_B}" "${CODE_B}")"
printf '%s\n' "${LOGIN_B}"
TOKEN_B="$(printf '%s' "${LOGIN_B}" | extract_token)"
echo

POST_CONTENT="${UNIQUE_MARKER}：A 发出了一张真实小纸条，等 B 来收。"

echo "[5/9] account A create post"
POST_RESPONSE="$(curl -fsS -X POST "${BASE_URL}/api/v1/posts" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN_A}" \
  -d "{\"content\":\"${POST_CONTENT}\",\"emotion\":\"confession\"}")"
printf '%s\n' "${POST_RESPONSE}"
echo

echo "[6/9] account B bootstrap"
BOOTSTRAP_B="$(curl -fsS "${BASE_URL}/api/v1/bootstrap" \
  -H "Authorization: Bearer ${TOKEN_B}")"
printf '%s\n' "${BOOTSTRAP_B}"
echo

echo "[7/9] verify B can receive A's post"
printf '%s' "${BOOTSTRAP_B}" | node -e '
let raw="";
process.stdin.on("data", d => raw += d);
process.stdin.on("end", () => {
  const parsed = JSON.parse(raw);
  const target = process.argv[1];
  const matched = (parsed.posts || []).find(post => post.content === target);
  if (!matched) {
    console.error("Did not find post in account B bootstrap.");
    process.exit(1);
  }
  process.stdout.write(JSON.stringify({
    found: true,
    postId: matched.id,
    author: matched.author?.displayName,
    city: matched.city
  }));
});' "${POST_CONTENT}"
echo

echo "[8/9] account B receive one note"
RECEIVE_B="$(curl -fsS "${BASE_URL}/api/v1/notes/receive" \
  -H "Authorization: Bearer ${TOKEN_B}")"
printf '%s\n' "${RECEIVE_B}"
echo
RECEIVED_POST_ID_B="$(printf '%s' "${RECEIVE_B}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); if (!parsed.item?.id) process.exit(1); process.stdout.write(parsed.item.id); });')"

echo "[9/9] account B comment on A's post and verify inbox"
POST_ID="$(printf '%s' "${POST_RESPONSE}" | node -e 'let raw=""; process.stdin.on("data", d => raw += d); process.stdin.on("end", () => { const parsed = JSON.parse(raw); if (!parsed.item?.id) process.exit(1); process.stdout.write(parsed.item.id); });')"
if [[ "${RECEIVED_POST_ID_B}" != "${POST_ID}" ]]; then
  echo "Expected account B to receive the latest post from account A first, but got ${RECEIVED_POST_ID_B}."
  exit 1
fi
curl -fsS -X POST "${BASE_URL}/api/v1/posts/${POST_ID}/comments" \
  -H 'Content-Type: application/json' \
  -H "Authorization: Bearer ${TOKEN_B}" \
  -d "{\"content\":\"${UNIQUE_MARKER}：B 已经收到并回复这张小纸条。\"}"
echo

INBOX_B="$(curl -fsS "${BASE_URL}/api/v1/notes/received" \
  -H "Authorization: Bearer ${TOKEN_B}")"
printf '%s\n' "${INBOX_B}"
echo

printf '%s' "${INBOX_B}" | node -e '
let raw="";
process.stdin.on("data", d => raw += d);
process.stdin.on("end", () => {
  const parsed = JSON.parse(raw);
  const target = process.argv[1];
  const matched = (parsed.items || []).find(entry => entry.post?.id === target);
  if (!matched) {
    console.error("Did not find received note in account B inbox.");
    process.exit(1);
  }
});' "${RECEIVED_POST_ID_B}"
