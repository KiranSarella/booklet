import 'package:booklet/ui/components/component_state.dart';
import 'package:booklet/ui/detail/editor/component_plain_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exports media URLs and captions while skipping local file paths', () {
    final image = ImageComponentState()
      ..mediaPath = 'assets/photo.png'
      ..caption = 'Photo caption';
    final video = VideoComponentState(mediaPath: 'https://example.com/video')
      ..caption = 'Video caption';
    final audio = AudioComponentState()..mediaPath = 'assets/audio.mp3';
    final states = [image, video, audio];
    for (final state in states) {
      addTearDown(state.dispose);
    }

    expect(
      componentsAsPlainText(states),
      'Photo caption\nhttps://example.com/video\nVideo caption',
    );
    expect(componentsAsPlainText([audio]), isEmpty);
  });

  test('exports the source URL from embed markup', () {
    final embed = EmbedComponentState(
      content: '<iframe src="https://example.com/player"></iframe>',
    );
    addTearDown(embed.dispose);
    expect(componentsAsPlainText([embed]), 'https://example.com/player');
  });
}
