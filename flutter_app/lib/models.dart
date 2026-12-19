class Song {
  final String id, title, artist, genre, audioUrl, coverStyle;
  final String sourceUrl, license, attribution;
  final int duration;

  Song.fromJson(Map<String, dynamic> json)
    : sourceUrl = json['source_url'] as String? ?? '',
      license = json['license'] as String? ?? '',
      attribution = json['attribution'] as String? ?? '',
      id = json['id'] as String,
      title = json['title'] as String,
      artist = json['artist'] as String,
      genre = json['genre'] as String,
      audioUrl = json['audio_url'] as String,
      coverStyle = json['cover_style'] as String? ?? '',
      duration = json['duration_seconds'] as int;
}

class MusicPlaylist {
  final int id, count;
  final String name;

  MusicPlaylist.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      count = json['song_count'] as int? ?? 0;
}

String musicTime(Duration duration) {
  final seconds = duration.inSeconds.clamp(0, 359999);
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
