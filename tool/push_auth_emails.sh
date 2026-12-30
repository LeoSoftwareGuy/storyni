#!/bin/bash
# Sends the sign-in emails (supabase/templates) and their settings
# (supabase/hosted/config.toml) to a hosted Supabase project (#612). Shows
# the exact change and asks before writing. Needs `supabase login`.
#
#   tool/push_auth_emails.sh <project-ref>
set -euo pipefail

ref="${1:?Usage: tool/push_auth_emails.sh <project-ref>}"
root="$(cd "$(dirname "$0")/.." && pwd)"

# The CLI reads templates only from inside its own project folder.
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/supabase"
cp "$root/supabase/hosted/config.toml" "$work/supabase/config.toml"
cp -R "$root/supabase/templates" "$work/supabase/templates"

supabase config push --workdir "$work" --project-ref "$ref"
