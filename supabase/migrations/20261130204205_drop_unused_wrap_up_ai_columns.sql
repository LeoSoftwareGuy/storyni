-- #395: drop the AI-rewrite bookkeeping on wrap_ups. Since #463 the
-- classic film's lines come from the notes (code_lines.ts), so no call
-- reads or writes ai_input_hash or ai_generation_count. ai_fields stays:
-- it holds those lines, and a kept film reuses them on "Rebuild film".
--
-- Down/revert notes: `alter table public.wrap_ups add column
-- ai_input_hash text, add column ai_generation_count int not null default 0
-- check (ai_generation_count >= 0);` — the values are not recoverable,
-- and nothing reads them.

alter table public.wrap_ups
  drop column ai_input_hash,
  drop column ai_generation_count;
