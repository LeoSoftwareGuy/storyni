import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/storyni_director/domain/entities/storyni_director_answer.dart';

void main() {
  test('the wording version matches the edge function config (#672)', () {
    final json =
        jsonDecode(
              File(
                'supabase/functions/generate_wrap_up/storyni_director.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect(json, {'wordingVersion': StoryniDirectorAnswer.currentWording});
  });

  test('only a yes to the current wording is on', () {
    expect(const StoryniDirectorAnswer(enabled: true).isOn, isTrue);
    expect(const StoryniDirectorAnswer(enabled: false).isOn, isFalse);
    expect(
      const StoryniDirectorAnswer(
        enabled: true,
        wordingVersion: StoryniDirectorAnswer.currentWording - 1,
      ).isOn,
      isFalse,
    );
  });
}
