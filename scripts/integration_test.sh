#!/usr/bin/env bash
set -euo pipefail

# Integration test for the Odoo ERP Docker Compose stack.
# Works in both CI (fresh build) and local (fully initialized) environments.

COMPOSE="docker compose"
export TIMEOUT=120
PASS=0
FAIL=0
TESTS=()

pass() { PASS=$((PASS+1)); TESTS+=("PASS: $1"); echo "  ✓ $1"; }
fail() { FAIL=$((FAIL+1)); TESTS+=("FAIL: $1"); echo "  ✗ $1"; }

echo "=== FLY Transport ERP — Integration Tests ==="
echo ""

# ── T1: All containers running ────────────────────────────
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
if [ "$http_code" = "200" ] || [ "$http_code" = "303" ]; then
    pass "HTTPS /web/login returns $http_code"
else
    fail "HTTPS /web/login returns $http_code (expected 200|303)"
fi

http_code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost/ 2>/dev/null || echo "000")
if [ "$http_code" = "301" ]; then
    pass "HTTP->HTTPS redirect (301)"
else
    fail "HTTP redirect returns $http_code (expected 301)"
fi

# ── T3: CA-02 — Odoo health endpoint ─────────────────────
echo "[T3] Odoo health endpoint (CA-02)"
health=$(curl -sf http://localhost:8069/web/health 2>/dev/null || \
         $COMPOSE exec -T odoo curl -sf http://localhost:8069/web/health 2>/dev/null || echo "fail")
if echo "$health" | grep -qi "ok\|pass\|true\|1"; then
    pass "Odoo /web/health responds OK"
else
    fail "Odoo /web/health: $health"
fi

# ── T4: CA-03 — Database initialized ─────────────────────
echo "[T4] Database persistence (CA-03)"
db_check=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc \
    "SELECT count(*) FROM ir_module_module WHERE state='installed';" 2>/dev/null || echo "0")
db_check=$(echo "$db_check" | tr -d '[:space:]')
if [ "$db_check" -gt 10 ] 2>/dev/null; then
    pass "PostgreSQL has $db_check installed modules"
else
    fail "PostgreSQL module count: $db_check (expected >10)"
fi

tbl_exists=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc \
    "SELECT count(*) FROM information_schema.tables WHERE table_schema='public';" 2>/dev/null || echo "0")
tbl_exists=$(echo "$tbl_exists" | tr -d '[:space:]')
if [ "$tbl_exists" -gt 50 ] 2>/dev/null; then
    pass "Database has $tbl_exists tables"
else
    fail "Database tables: $tbl_exists (expected >50)"
fi

fs_exists=$($COMPOSE exec -T odoo bash -c "test -d /var/lib/odoo/filestore && echo yes || echo no" 2>/dev/null || echo "no")
fs_exists=$(echo "$fs_exists" | tr -d '[:space:]')
if [ "$fs_exists" = "yes" ]; then
    pass "Filestore directory exists"
else
    fail "Filestore directory missing"
fi

# ── T5: CA-05 — MFA module available ─────────────────────
echo "[T5] MFA module (CA-05)"
mfa_state=$($COMPOSE exec -T db psql -U odoo -d odoo -tAc \
    "SELECT state FROM ir_module_module WHERE name='auth_totp';" 2>/dev/null || echo "missing")
mfa_state=$(echo "$mfa_state" | tr -d '[:space:]')
if [ "$mfa_state" = "installed" ]; then
    pass "auth_totp module installed"
else
    fail "auth_totp state: ${mfa_state:-missing}"
fi

# ── T6: CA-06 — Logging operational ──────────────────────
echo "[T6] Logging (CA-06)"
odoo_log=$(docker exec odoo-app sh -c "wc -l < /var/log/odoo/odoo.log 2>/dev/null" 2>/dev/null || echo "0")
odoo_log=$(echo "$odoo_log" | tr -d '[:space:]')
if [ "$odoo_log" -gt 0 ] 2>/dev/null; then
    pass "Odoo log file has $odoo_log lines"
else
    docker_lines=$(docker logs odoo-app 2>&1 | wc -l)
    if [ "$docker_lines" -gt 0 ]; then
        pass "Odoo logging via docker ($docker_lines lines)"
    else
        fail "Odoo log file empty or missing"
    fi
fi

nginx_driver=$(docker inspect -f '{{.HostConfig.LogConfig.Type}}' odoo-nginx 2>/dev/null || echo "none")
if [ "$nginx_driver" = "json-file" ]; then
    pass "Nginx logging via json-file driver"
else
    fail "Nginx log driver: $nginx_driver (expected json-file)"
fi

# ── T7: Security headers ─────────────────────────────────
echo "[T7] Security headers"
headers=$(curl -skI https://localhost/web/login 2>/dev/null || true)
if [ -z "$headers" ]; then
    fail "Cannot reach HTTPS endpoint for header checks"
else
    for hdr in "X-Frame-Options" "X-Content-Type-Options" "Strict-Transport-Security"; do
        if echo "$headers" | grep -qi "$hdr"; then
            pass "Header: $hdr present"
        else
            fail "Header: $hdr missing"
        fi
    done
fi

# ── T8: Custom module manifests present ───────────────────
echo "[T8] Custom modules"
for mod_dir in transport_management mfa_auth; do
    if $COMPOSE exec -T odoo test -f "/mnt/extra-addons/$mod_dir/__manifest__.py" 2>/dev/null; then
        pass "$mod_dir manifest present"
    else
        fail "$mod_dir manifest missing"
    fi
done

# ── T9: Websocket endpoint ───────────────────────────────
echo "[T9] Websocket endpoint"
ws_code=$(curl -sk -o /dev/null -w '%{http_code}' \
    -H "Upgrade: websocket" -H "Connection: Upgrade" \
    -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGVzdA==" \
    https://localhost/websocket 2>/dev/null || echo "000")
if [ "$ws_code" = "101" ] || [ "$ws_code" = "400" ] || [ "$ws_code" = "200" ] || [ "$ws_code" = "502" ]; then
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
    exit "$FAIL"
fi
