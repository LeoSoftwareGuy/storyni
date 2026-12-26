# Audio credits

- `sky_story_upbeat.m4a` — the Sky Story film's music (#345). Supplied by
  the project owner, who confirmed it is cleared for use in the app and
  for being committed to this repository. The first 80 s of the original
  track (102 s), re-encoded to AAC 128 kbps with a 3 s fade at the end.
- `golden_vows_wedding.m4a` — the Golden Vows film's music (#346).
  "Wedding - Wedding Music" by PaulYudin, from Pixabay:
  https://pixabay.com/music/wedding-wedding-wedding-music-574002/
  (published 2026-07-28, downloaded 2026-11-12). Pixabay Content License
  (https://pixabay.com/service/license-summary/): free use, no attribution
  required, used here inside the generated film rather than distributed
  on its own. The page marks the track "Content ID Registered": a film
  posted to YouTube can receive a Content ID claim. The whole original
  track (102.9 s), re-encoded to AAC 128 kbps; the film fades it out
  with its own ending.
- `neon_night_melodic_techno.m4a` — the Neon Night film's music (#388,
  replacing #363's "Summer Party" pieces). "Melodic Techno 04" by
  vjgalaxy, from Pixabay (track id 513315; downloaded 2026-11-30 as
  `vjgalaxy-melodic-techno-04-513315.mp3`, 224.9 s). Pixabay Content
  License (https://pixabay.com/service/license-summary/): free use, no
  attribution required, modifying allowed; used here inside the generated
  film rather than distributed on its own. 128 bpm. The film plays one
  continuous cut: from 2:07.625 (the downbeat at the owner's chosen 2:08,
  so the film's beat 0 is a kick) for 78.75 s (42 bars, longer than the
  75 s longest film), 2 ms fade in, 1.5 s fade out, re-encoded to AAC
  128 kbps, 44.1 kHz (was 48 kHz; converted once for the saved video,
  #617, same length and sample-aligned). It opens with 2 quiet bars; the drop is bar 3
  (3.75 s).
- `field_notes_folk_hip_hop.m4a` — the Field Notes film's music (#494).
  "Folk Hip Hop" by vibehorn, from Pixabay:
  https://pixabay.com/music/beats-folk-hip-hop-424987/ (track id 424987;
  downloaded 2026-12-05 as `vibehorn-folk-hip-hop-424987.mp3`, 128.6 s).
  Pixabay Content License
  (https://pixabay.com/service/license-summary/): free use, no
  attribution required, modifying allowed; used here inside the generated
  film rather than distributed on its own. 99 bpm, 4/4. The film plays one continuous cut: from
  0.025 s (the first downbeat, so the film's beat 0 is one) for 80 s
  (33 bars, longer than the 75 s longest film), 3 s fade out, re-encoded
  to AAC 128 kbps, 44.1 kHz. It opens with 4 quiet bars; the band comes
  in at bar 5 (about 9.7 s).
- `first_snow_acoustic_folk.m4a` — the First Snow film's music (#592,
  replacing #508's synthesized placeholder). "Acoustic Folk" by
  thesilentthunder, from Pixabay (track id 597954; downloaded 2026-12-17 as
  `thesilentthunder-acoustic-folk-597954.mp3`, 166 s). Pixabay Content
  License (https://pixabay.com/service/license-summary/): free use, no
  attribution required, modifying allowed; used here inside the generated
  film rather than distributed on its own. About 120 bpm (measured, not
  the page's), played at its natural speed: the film keeps its own
  86–92 bpm clock (#557), so cuts aren't tied to the music's beats. The
  first 80 s (longer than the 75 s longest film), 3 s fade out, re-encoded
  to AAC 128 kbps, 44.1 kHz.
- `sunkissed_afrobeat.m4a` — the Sunkissed film's music (#571,
  replacing #551's synthesized placeholder). "Afrobeat" by kiravale, from
  Pixabay (track id 593655; downloaded 2026-12-16 as
  `kiravale-afrobeat-593655.mp3`, 75.8 s). Pixabay Content License
  (https://pixabay.com/service/license-summary/): free use, no attribution
  required, modifying allowed; used here inside the generated film rather
  than distributed on its own. 106 bpm, played at its natural speed: the
  film keeps its own 86 bpm clock (#557), so cuts aren't tied to the
  music's beats. The whole track (75.8 s, longer than the 75 s longest
  film; it ends on its own fade), re-encoded to AAC 128 kbps, 44.1 kHz
  (was 48 kHz; converted once for the saved video, #617, same length and
  sample-aligned).

Every track is AAC at 44.1 kHz: a saved video's music reader hung on the
48 kHz tracks in the iOS Simulator (#617).
`test/features/wrap_up/presentation/film/export/film_frame_source_test.dart`
checks every `.m4a` here.
