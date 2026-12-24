# Balloon loading: strings

Final wording, exactly as it appears in `balloon-loading.html` and the PNGs. One row per piece of text, grouped by state.

**Placeholders**
- `{pct}` is a percentage. Format it with the locale's percent formatter, never by hand: EN gives `42%`, RU gives `42 %` with a no-break space (U+00A0).
- `{mb}` is a whole number of megabytes, rounded up to the nearest 50.

**Notation:** `·` is U+00B7 with a space on each side; `…` is U+2026; apostrophes are U+2019 (’).

**Fonts:** headlines use Fraunces, which has no Cyrillic. Russian headlines fall back to the next serif in the stack (the prototype uses Noto Serif / PT Serif / Georgia). Pick the app's Cyrillic serif explicitly.

## Building the film (full screen)

| Key | State | Role | EN | RU |
|---|---|---|---|---|
| `build_headline` | Building, Building > 45 s, Ready | Headline | Making your film | Собираем ваш фильм |
| `build_line_photos` | Building, slot 1 of 5 | Small line, rotates every 4 s | Gathering your photos | Собираем фотографии |
| `build_line_notes` | Building, slot 2 | Small line | Reading your notes | Читаем ваши заметки |
| `build_line_moments` | Building, slot 3 | Small line | Choosing the best moments | Выбираем лучшие моменты |
| `build_line_scenes` | Building, slot 4 | Small line | Setting the scenes | Расставляем сцены |
| `build_line_music` | Building, slot 5 | Small line | Adding the music | Добавляем музыку |
| `build_line_almost` | Phone has started composing | Small line | Almost ready | Почти готово |
| `build_line_long` | Building > 45 s | Small line, fixed | Taking a little longer than usual | Чуть дольше обычного |
| `build_fail_headline` | Building failed | Headline | We couldn’t make your film | Не получилось собрать фильм |
| `build_fail_line` | Building failed | Small line | Check your connection and try again. | Проверьте интернет и попробуйте снова. |
| `try_again` | Building failed | Primary button | Try again | Попробовать снова |
| `close` | All building states | VoiceOver label for the × button | Close | Закрыть |

## Saving the video (bottom sheet)

| Key | State | Role | EN | RU |
|---|---|---|---|---|
| `save_headline` | Saving | Headline | Saving your film | Сохраняем фильм |
| `save_line` | Saving | Small line under the path | {pct} · keep Storyni open | {pct} · не закрывайте Storyni |
| `cancel` | Saving, Paused, Failed, No space, No permission | Quiet text button | Cancel | Отмена |
| `save_done_headline` | Saved | Headline | Saved to Photos | Сохранено в Фото |
| `share` | Saved | Primary button | Share | Поделиться |
| `done` | Saved | Quiet text button | Done | Готово |
| `save_paused_headline` | Paused | Headline | Paused at {pct} | Пауза на {pct} |
| `continue` | Paused | Primary button | Continue | Продолжить |
| `save_fail_headline` | Failed | Headline | Couldn’t save the video | Не удалось сохранить видео |
| `try_again` | Failed, No space | Primary button | Try again | Попробовать снова |
| `save_space_headline` | No space | Headline | Not enough space on your phone | Мало места на телефоне |
| `save_space_line` | No space | Small line | Free up about {mb} MB and try again. | Освободите около {mb} МБ и попробуйте снова. |
| `save_permission_headline` | No permission | Headline | Storyni can’t save to Photos | Storyni не может сохранить в Фото |
| `open_settings` | No permission | Primary button | Open Settings | Открыть настройки |
| `save_video` | Entry point (film player / options) | Button | Save video | Сохранить видео |

## Inline small

| Key | State | Role | EN | RU |
|---|---|---|---|---|
| `inline_making` | Film button while a film builds in the background | Button label next to the 28 pt balloon | Making… | Собираем… |
| `inline_saving` | Film options row while a video saves | Row label next to the 28 pt balloon | Saving · {pct} | Сохраняем · {pct} |

## Accessibility announcements

These are spoken, not shown.

| Key | When | EN | RU |
|---|---|---|---|
| `a11y_save_progress` | Saving reaches 25 %, 50 %, 75 % | Saving your film, {pct} | Сохраняем фильм, {pct} |
| `a11y_saved` | Land finishes | Saved to Photos | Сохранено в Фото |

## Notes

- **From the brief, word for word:** every string except `close`, `cancel`'s RU «Отмена», `save_video`, `inline_making` / `inline_saving` RU and the two announcements. Those were added to complete the set.
- **The brief's English percent.** The brief wrote "42 %" for English. The locale formatter gives "42%", which the prototype uses.
- **Repeated verb in Russian.** `build_headline` and `build_line_photos` both use «Собираем». «Отбираем фотографии» would avoid it; not changed.
- **In the prototype only, not shipped:** "Day 1", "6 photos · 1 note" and "Change style" are mock content around the inline examples.
