#!/usr/bin/env bash
# Film passes (#600): concurrent unlock taps spend one pass.
#
# Needs committed data and parallel sessions, which a pgTAP transaction
# can't give, so it runs against the LOCAL stack only (`supabase start`):
#   bash supabase/tests/film_passes_concurrency.sh
# It creates a throwaway user, and deletes it (and everything it owns)
# at the end.
set -euo pipefail

DB_URL="${DB_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"
case "$DB_URL" in
  *127.0.0.1*|*localhost*) ;;
  *) echo "refusing: DB_URL is not local" >&2; exit 2 ;;
esac

PSQL=(psql "$DB_URL" -v ON_ERROR_STOP=1 -qtA)
if ! command -v psql >/dev/null; then
  PSQL=(docker exec -i supabase_db_traviato psql -U postgres -d postgres -v ON_ERROR_STOP=1 -qtA)
fi

U=00000000-0000-0000-0000-0000000c0c0c
T1=30000000-0000-0000-0000-000000000001
T2=30000000-0000-0000-0000-000000000002
T3=30000000-0000-0000-0000-000000000003

cleanup() { "${PSQL[@]}" -c "delete from auth.users where id = '$U';" >/dev/null; }
trap cleanup EXIT
cleanup

"${PSQL[@]}" <<SQL >/dev/null
insert into auth.users (id, email, raw_user_meta_data) values ('$U', 'concurrency@test.local', '{}');
insert into public.trips (id, user_id, name, start_date, end_date) values
  ('$T1', '$U', 'One', '2026-01-01', '2026-01-02'),
  ('$T2', '$U', 'Two', '2026-01-01', '2026-01-02'),
  ('$T3', '$U', 'Three', '2026-01-01', '2026-01-02');
insert into public.wrap_ups (trip_id, content) values ('$T1', '{}'), ('$T2', '{}'), ('$T3', '{}');
update public.entitlements set first_film_at = now() where user_id = '$U';
select public.credit_film_passes('$U', 1, 'storyni_film_pass_1', 'APP_STORE', 'concurrency-1');
SQL

tap() {
  "${PSQL[@]}" -c "set request.jwt.claims = '{\"sub\":\"$U\",\"role\":\"authenticated\"}'; set role authenticated; select public.unlock_film('$1') ->> 'unlocked_by';" 2>&1 || true
}

# 1. Eight taps at once on the same film: one pass spent.
for _ in $(seq 8); do tap "$T1" & done; wait
# 2. One pass left? No: 0. Credit one, then race two different films.
"${PSQL[@]}" -c "select public.credit_film_passes('$U', 1, 'storyni_film_pass_1', 'APP_STORE', 'concurrency-2');" >/dev/null
out=$( { tap "$T2" & tap "$T3" & wait; } )

balance=$("${PSQL[@]}" -c "select public.film_pass_balance('$U');")
spends=$("${PSQL[@]}" -c "select count(*) from public.film_pass_ledger where user_id = '$U' and reason = 'spend';")
unlocks=$("${PSQL[@]}" -c "select count(*) from public.film_unlocks where user_id = '$U';")

echo "two films raced: $(echo "$out" | tr '\n' ' ')"
echo "balance=$balance spends=$spends unlocks=$unlocks"
if [ "$balance" = "0" ] && [ "$spends" = "2" ] && [ "$unlocks" = "2" ]; then
  echo "PASS: concurrent taps spend one pass each time"
else
  echo "FAIL: expected balance=0 spends=2 unlocks=2" >&2
  exit 1
fi
