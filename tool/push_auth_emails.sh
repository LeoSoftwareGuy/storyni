#!/bin/bash
# Sends the sign-in emails (supabase/templates) and their settings
# (supabase/hosted/config.toml) to a hosted Supabase project (#612), and no
# other setting (#691). Shows the changes and stops; with --apply it also
# sends them, after a typed "y". How to: docs/auth-emails.md.
#
#   tool/push_auth_emails.sh <project-ref> [--apply]
set -euo pipefail

cd "$(dirname "$0")/.."
exec dart run tool/push_auth_emails.dart "$@"
