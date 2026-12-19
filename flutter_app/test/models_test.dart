import 'package:flutter_test/flutter_test.dart';
import 'package:ritmo_app/models.dart';

void main() {
  test('formats playback time', () {
    expect(musicTime(Duration.zero), '0:00');
    expect(musicTime(const Duration(seconds: 125)), '2:05');
  });

  test('reads catalog metadata', () {
    final song = Song.fromJson({
      'id': 'demo',
      'title': 'Demo',
      'artist': 'Artista',
      'genre': 'Ambient',
      'audio_url': 'https://example.com/demo.ogg',
      'duration_seconds': 125,
    });
    expect(song.id, 'demo');
    expect(song.duration, 125);
    expect(song.coverStyle, isEmpty);
  });

  test('reads playlist counts', () {
    final playlist = MusicPlaylist.fromJson({
      'id': 1,
      'name': 'Favoritas',
      'song_count': 3,
    });
    expect(playlist.count, 3);
  });
}
