#!/usr/bin/env bash
set -euo pipefail

# Integration test for the Odoo ERP Docker Compose stack.
# Validates CA-01 (reverse proxy), CA-02 (containerized), CA-03 (persistence),
# CA-05 (MFA module), CA-06 (logging).

COMPOSE="docker compose"
TIMEOUT=120
PASS=0
FAIL=0
TESTS=()

pass() { PASS=$((PASS+1)); TESTS+=("PASS: $1"); echo "  ✓ $1"; }
fail() { FAIL=$((FAIL+1)); TESTS+=("FAIL: $1"); echo "  ✗ $1"; }

echo "=== FLY Transport ERP — Integration Tests ==="
echo ""

# ── T1: All containers running and healthy ────────────────
echo "[T1] Container health"
for svc in odoo-app odoo-db odoo-nginx; do
    status=$(docker inspect -f '{{.State.Status}}' "$svc" 2>/dev/null || echo "missing")
    if [ "$status" = "running" ]; then
        pass "$svc is running"
    else
        fail "$svc not running ($status)"
    fi
done

# ── T2: CA-01 — HTTPS reverse proxy responds ─────────────
echo "[T2] HTTPS reverse proxy (CA-01)"
http_code=$(curl -sk -o /dev/null -w '%{http_code}' https://localhost/web/login 2>/dev/null || echo "000")
if [ "$http_code" = "200" ]; then
    pass "HTTPS /web/login returns 200"
else
    fail "HTTPS /web/login returns $http_code (expected 200)"
fi

# HTTP->HTTPS redirect
http_code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost/ 2>/dev/null || echo "000")
if [ "$http_code" = "301" ]; then
    pass "HTTP->HTTPS redirect (301)"
else
    fail "HTTP redirect returns $http_code (expected 301)"
fi

# ── T3: CA-02 — Odoo health endpoint ─────────────────────
echo "[T3] Odoo health endpoint (CA-02)"
health=$(docker compose exec -T odoo curl -sf http://localhost:8069/web/health 2>/dev/null || echo "fail")
if echo "$health" | grep -qi "ok\|pass\|true\|1"; then
    pass "Odoo /web/health responds OK"
else
    fail "Odoo /web/health: $health"
fi

# ── T4: CA-03 — Database persistence ─────────────────────
echo "[T4] Database persistence (CA-03)"
db_check=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc "SELECT count(*) FROM ir_module_module WHERE state='installed';" 2>/dev/null || echo "0")
db_check=$(echo "$db_check" | tr -d '[:space:]')
if [ "$db_check" -gt 50 ] 2>/dev/null; then
    pass "PostgreSQL has $db_check installed modules"
else
    fail "PostgreSQL module count: $db_check (expected >50)"
fi

# Transport module tables exist
tbl_check=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc "SELECT count(*) FROM information_schema.tables WHERE table_name LIKE 'transport_%';" 2>/dev/null || echo "0")
tbl_check=$(echo "$tbl_check" | tr -d '[:space:]')
if [ "$tbl_check" -ge 3 ] 2>/dev/null; then
    pass "Transport tables exist ($tbl_check tables)"
else
    fail "Transport tables: $tbl_check (expected >=3)"
fi

# Filestore directory exists with data
fs_count=$($COMPOSE exec -T odoo bash -c "ls /var/lib/odoo/filestore/odoo/ 2>/dev/null | wc -l" 2>/dev/null || echo "0")
fs_count=$(echo "$fs_count" | tr -d '[:space:]')
if [ "$fs_count" -gt 10 ] 2>/dev/null; then
    pass "Filestore has $fs_count directories"
else
    fail "Filestore directory count: $fs_count (expected >10)"
fi

# ── T5: CA-05 — MFA module installed ─────────────────────
echo "[T5] MFA module (CA-05)"
mfa_state=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc "SELECT state FROM ir_module_module WHERE name='auth_totp';" 2>/dev/null || echo "missing")
mfa_state=$(echo "$mfa_state" | tr -d '[:space:]')
if [ "$mfa_state" = "installed" ]; then
    pass "auth_totp module installed"
else
    fail "auth_totp state: $mfa_state"
fi

# ── T6: CA-06 — Logging operational ──────────────────────
echo "[T6] Logging (CA-06)"
log_lines=$(docker logs --tail=5 odoo-app 2>/dev/null | wc -l || echo "0")
log_lines2=$(docker logs --tail=5 odoo-app 2>&1 >/dev/null | wc -l || echo "0")
total_log=$((log_lines + log_lines2))
if [ "$total_log" -gt 0 ]; then
    pass "Odoo container logs accessible ($total_log lines)"
else
    fail "No Odoo container logs"
fi

nginx_log=$(docker exec odoo-nginx sh -c "wc -l < /var/log/nginx/access.log" 2>/dev/null || echo "0")
nginx_log=$(echo "$nginx_log" | tr -d '[:space:]')
if [ "$nginx_log" -gt 0 ] 2>/dev/null; then
    pass "Nginx access log has $nginx_log entries"
else
    fail "Nginx access log empty"
fi

# ── T7: Security headers ─────────────────────────────────
echo "[T7] Security headers"
headers=$(curl -skI https://localhost/web/login 2>/dev/null)
for hdr in "X-Frame-Options" "X-Content-Type-Options" "Strict-Transport-Security"; do
    if echo "$headers" | grep -qi "$hdr"; then
        pass "Header: $hdr present"
    else
        fail "Header: $hdr missing"
    fi
done

# ── T8: Custom modules ───────────────────────────────────
echo "[T8] Custom modules"
for mod in transport_management fly_theme; do
    mod_state=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc "SELECT state FROM ir_module_module WHERE name='$mod';" 2>/dev/null || echo "missing")
    mod_state=$(echo "$mod_state" | tr -d '[:space:]')
    if [ "$mod_state" = "installed" ]; then
        pass "$mod installed"
    else
        fail "$mod state: $mod_state"
    fi
done

# ── T9: Websocket endpoint ───────────────────────────────
echo "[T9] Websocket endpoint"
ws_code=$(curl -sk -o /dev/null -w '%{http_code}' \
    -H "Upgrade: websocket" -H "Connection: Upgrade" \
    -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGVzdA==" \
    https://localhost/websocket 2>/dev/null || echo "000")
if [ "$ws_code" = "101" ] || [ "$ws_code" = "400" ]; then
    pass "Websocket endpoint responds ($ws_code)"
else
    fail "Websocket endpoint: $ws_code"
fi

# ── Summary ───────────────────────────────────────────────
echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
for t in "${TESTS[@]}"; do echo "  $t"; done
echo ""
if [ "$FAIL" -eq 0 ]; then
    echo "ALL TESTS PASSED"
    exit 0
else
    echo "SOME TESTS FAILED"
    exit 1
fi
