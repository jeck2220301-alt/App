import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'models.dart';
import 'ritmo_api.dart';

class RitmoController extends ChangeNotifier {
  final api = RitmoApi();
  final player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Map<String, dynamic>? user;
  List<Song> songs = [], favorites = [], playlistSongs = [];
  List<MusicPlaylist> playlists = [];
  List<Song> queue = [];
  int index = -1;
  int? openPlaylist;
  bool playing = false, loading = true, muted = false;
  double volume = 0.8;
  Duration position = Duration.zero, duration = Duration.zero;
  String? error;
  Song? get current => index >= 0 && index < queue.length ? queue[index] : null;
  bool isFavorite(Song song) => favorites.any((s) => s.id == song.id);

  RitmoController() {
    _subscriptions.addAll([
      player.onPlayerStateChanged.listen((state) {
        playing = state == PlayerState.playing;
        notifyListeners();
      }),
      player.onPositionChanged.listen((value) {
        position = value;
        notifyListeners();
      }),
      player.onDurationChanged.listen((value) {
        duration = value;
        notifyListeners();
      }),
      player.onPlayerComplete.listen((_) {
        if (index + 1 < queue.length) {
          next();
        } else {
          position = Duration.zero;
          playing = false;
          notifyListeners();
        }
      }),
    ]);
  }

  List<Song> _songs(dynamic data) => (data as List<dynamic>)
      .map((e) => Song.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> initialize() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final session = await api.session();
      user = session['user'] as Map<String, dynamic>?;
      final catalog = await api.get('/songs');
      songs = _songs(catalog['songs']);
      if (user != null) await refreshLibrary();
    } catch (e) {
      error = _message(e);
    }
    loading = false;
    notifyListeners();
  }

  String _message(Object e) => e is ApiError
      ? e.message
      : 'No se pudo completar la operación. Comprueba la conexión con Ritmo.';
  Future<bool> run(Future<void> Function() action) async {
    error = null;
    try {
      await action();
      notifyListeners();
      return true;
    } catch (e) {
      error = _message(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshLibrary() async {
    final data = await api.get('/library');
    favorites = _songs(data['favorites']);
    playlists = (data['playlists'] as List)
        .map((e) => MusicPlaylist.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> signIn(String email, String password, {String? name}) async {
    await api.authenticate(email, password, name: name);
    final session = await api.session();
    user = session['user'] as Map<String, dynamic>?;
    if (user == null) throw ApiError('No se pudo iniciar sesión.');
    await refreshLibrary();
  }

  Future<void> signOut() async {
    await api.logout();
    await api.session();
    user = null;
    favorites = [];
    playlists = [];
    playlistSongs = [];
    openPlaylist = null;
  }

  Future<void> favorite(Song song) async {
    await api.post('/favorites/${song.id}', {'saved': !isFavorite(song)});
    await refreshLibrary();
  }

  Future<void> createPlaylist(String name) async {
    await api.post('/playlists', {'name': name});
    await refreshLibrary();
  }

  Future<void> showPlaylist(int id) async {
    final data = await api.get('/playlists/$id');
    playlistSongs = _songs(data['songs']);
    openPlaylist = id;
  }

  void closePlaylist() {
    openPlaylist = null;
    notifyListeners();
  }

  Future<void> changePlaylist(int id, Song song, bool saved) async {
    await api.post('/playlists/$id/songs/${song.id}', {'saved': saved});
    await refreshLibrary();
    if (openPlaylist == id) await showPlaylist(id);
  }

  Future<void> renamePlaylist(int id, String name) async {
    await api.post('/playlists/$id/rename', {'name': name});
    await refreshLibrary();
  }

  Future<void> deletePlaylist(int id) async {
    await api.post('/playlists/$id/delete', {});
    openPlaylist = null;
    playlistSongs = [];
    await refreshLibrary();
  }

  Future<void> updateProfile(String name) async {
    final data = await api.post('/me', {'display_name': name});
    user = data['user'] as Map<String, dynamic>;
  }

  Future<void> playSong(Song song, List<Song> list) async {
    queue = List.of(list);
    index = queue.indexWhere((s) => s.id == song.id);
    if (index < 0) return;
    await _playCurrent();
  }

  Future<void> _playCurrent() async {
    final song = current;
    if (song == null) return;
    position = Duration.zero;
    duration = Duration(seconds: song.duration);
    notifyListeners();
    await player.play(UrlSource(song.audioUrl));
    await player.setVolume(muted ? 0 : volume);
  }

  Future<void> toggle() async {
    if (current == null) return;
    if (playing) {
      await player.pause();
    } else if (player.state == PlayerState.paused) {
      await player.resume();
    } else {
      await _playCurrent();
    }
  }

  Future<void> next() async {
    if (index + 1 < queue.length) {
      index++;
      await _playCurrent();
    }
  }

  Future<void> previous() async {
    if (position.inSeconds > 3) {
      await seek(Duration.zero);
    } else if (index > 0) {
      index--;
      await _playCurrent();
    }
  }

  Future<void> seek(Duration value) async {
    await player.seek(value);
    position = value;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    volume = value;
    muted = value == 0;
    await player.setVolume(value);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    muted = !muted;
    await player.setVolume(
      muted
          ? 0
          : volume == 0
          ? 0.8
          : volume,
    );
    if (!muted && volume == 0) volume = 0.8;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    player.dispose();
    api.close();
    super.dispose();
  }
}
