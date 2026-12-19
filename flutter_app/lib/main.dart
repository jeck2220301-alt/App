import 'package:flutter/material.dart';

import 'cover_art.dart';
import 'models.dart';
import 'ritmo_controller.dart';

const background = Color(0xFF0F172A);
const panel = Color(0xFF1E293B);
const accent = Color(0xFF10B981);
const muted = Color(0xFF94A3B8);

void main() => runApp(const RitmoApp());

class PlaybackSlider extends StatefulWidget {
  final Duration position;
  final double total;
  final ValueChanged<double> onSeek;
  const PlaybackSlider({
    super.key,
    required this.position,
    required this.total,
    required this.onSeek,
  });

  @override
  State<PlaybackSlider> createState() => _PlaybackSliderState();
}

class _PlaybackSliderState extends State<PlaybackSlider> {
  double? dragging;

  @override
  Widget build(BuildContext context) => Slider(
    value: (dragging ?? widget.position.inMilliseconds.toDouble()).clamp(
      0,
      widget.total,
    ),
    max: widget.total,
    onChanged: (value) => setState(() => dragging = value),
    onChangeEnd: (value) {
      widget.onSeek(value);
      setState(() => dragging = null);
    },
  );
}

class RitmoApp extends StatelessWidget {
  const RitmoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ritmo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(primary: accent, surface: panel),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: const MusicHome(),
  );
}

class MusicHome extends StatefulWidget {
  const MusicHome({super.key});
  @override
  State<MusicHome> createState() => _MusicHomeState();
}

class _MusicHomeState extends State<MusicHome> {
  final c = RitmoController();
  final search = TextEditingController();
  int page = 0;
  String query = '';
  static const labels = ['Inicio', 'Explorar', 'Mi música', 'Perfil'];
  static const icons = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.library_music_rounded,
    Icons.person_rounded,
  ];

  @override
  void initState() {
    super.initState();
    c.initialize();
  }

  @override
  void dispose() {
    c.dispose();
    search.dispose();
    super.dispose();
  }

  Future<bool> perform(Future<void> Function() action) async {
    final ok = await c.run(action);
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(c.error ?? 'Ocurrió un error.')));
    }
    return ok;
  }

  void navigate(int n) {
    setState(() {
      page = n;
      query = '';
      search.clear();
    });
    c.closePlaylist();
  }

  Future<String?> askName(String title, [String initial = '']) async {
    final input = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: input,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Nombre'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (input.text.trim().isNotEmpty) {
                Navigator.pop(context, input.text.trim());
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    input.dispose();
    return result;
  }

  Future<void> authDialog() async {
    final email = TextEditingController(),
        password = TextEditingController(),
        name = TextEditingController();
    bool register = false, busy = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(register ? 'Crear cuenta' : 'Iniciar sesión'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (register)
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                  ),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Correo'),
                ),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () => setDialog(() => register = !register),
              child: Text(register ? 'Ya tengo cuenta' : 'Crear cuenta'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (email.text.trim().isEmpty ||
                          password.text.isEmpty ||
                          (register && name.text.trim().isEmpty)) {
                        return;
                      }
                      setDialog(() => busy = true);
                      final ok = await perform(
                        () => c.signIn(
                          email.text.trim(),
                          password.text,
                          name: register ? name.text.trim() : null,
                        ),
                      );
                      if (!dialogContext.mounted) return;
                      if (ok) {
                        Navigator.pop(dialogContext);
                      } else {
                        setDialog(() => busy = false);
                      }
                    },
              child: Text(busy ? 'Espera…' : 'Continuar'),
            ),
          ],
        ),
      ),
    );
    email.dispose();
    password.dispose();
    name.dispose();
  }

  Widget cover(Song song, double size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: CustomPaint(
        size: Size.square(size),
        painter: CoverArt(song.coverStyle),
      ),
    );
  }

  Widget heading(String title, [String? subtitle]) => Padding(
    padding: const EdgeInsets.only(bottom: 16, top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
        ),
        if (subtitle != null)
          Text(subtitle, style: const TextStyle(color: muted)),
      ],
    ),
  );

  Future<void> songMenu(Song song) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text(song.title), subtitle: Text(song.artist)),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Información de la grabación'),
              onTap: () {
                Navigator.pop(sheet);
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(song.title),
                    content: SingleChildScrollView(
                      child: SelectableText(
                        [
                          song.attribution,
                          song.license,
                          song.sourceUrl,
                        ].where((s) => s.isNotEmpty).join('\n\n'),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cerrar'),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (c.user == null)
              ListTile(
                leading: const Icon(Icons.login),
                title: const Text('Iniciar sesión para guardar'),
                onTap: () {
                  Navigator.pop(sheet);
                  authDialog();
                },
              ),
            if (c.user != null)
              ListTile(
                leading: const Icon(Icons.favorite),
                title: Text(
                  c.isFavorite(song)
                      ? 'Quitar de favoritos'
                      : 'Guardar en favoritos',
                ),
                onTap: () {
                  Navigator.pop(sheet);
                  perform(() => c.favorite(song));
                },
              ),
            for (final p in c.playlists)
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: Text('Añadir a ${p.name}'),
                onTap: () {
                  Navigator.pop(sheet);
                  perform(() => c.changePlaylist(p.id, song, true));
                },
              ),
            if (c.user != null)
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('Crear playlist'),
                onTap: () async {
                  Navigator.pop(sheet);
                  final name = await askName('Nueva playlist');
                  if (name != null &&
                      await perform(() => c.createPlaylist(name))) {
                    final p = c.playlists.firstWhere((p) => p.name == name);
                    await perform(() => c.changePlaylist(p.id, song, true));
                  }
                },
              ),
            if (c.openPlaylist != null &&
                c.playlistSongs.any((s) => s.id == song.id))
              ListTile(
                leading: const Icon(Icons.remove_circle_outline),
                title: const Text('Quitar de esta playlist'),
                onTap: () {
                  final id = c.openPlaylist!;
                  Navigator.pop(sheet);
                  perform(() => c.changePlaylist(id, song, false));
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget songList(List<Song> list) {
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          'No hay canciones para mostrar.',
          style: TextStyle(color: muted),
        ),
      );
    }
    return Column(
      children: [
        for (final song in list)
          Card(
            color: panel,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: cover(song, 50),
              title: Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${song.artist} · ${song.genre} · ${musicTime(Duration(seconds: song.duration))}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => perform(() => c.playSong(song, list)),
              trailing: IconButton(
                icon: const Icon(Icons.more_horiz),
                onPressed: () => songMenu(song),
              ),
            ),
          ),
      ],
    );
  }

  Widget catalog() {
    final artSize = MediaQuery.sizeOf(context).width >= 850 ? 160.0 : 112.0;
    final list = c.songs
        .where(
          (s) => '${s.title} ${s.artist}'.toLowerCase().contains(
            query.toLowerCase(),
          ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(
          page == 0 ? 'Tu espacio musical' : 'Explorar',
          'Descubre el catálogo de Ritmo',
        ),
        TextField(
          controller: search,
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
            hintText: 'Buscar título o artista',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          page == 0 ? 'Canciones destacadas' : 'Catálogo',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (page == 0 && query.isEmpty && list.isNotEmpty)
          SizedBox(
            height: artSize + 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => InkWell(
                onTap: () => perform(() => c.playSong(list[i], list)),
                child: Column(
                  children: [
                    cover(list[i], artSize),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: artSize,
                      child: Text(
                        list[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(
                      width: artSize,
                      child: Text(
                        list[i].artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        songList(list),
      ],
    );
  }

  Widget library() {
    if (c.user == null) return guest();
    final selected = c.playlists.where((p) => p.id == c.openPlaylist);
    if (c.openPlaylist != null && selected.isNotEmpty) {
      final p = selected.first;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: c.closePlaylist,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Mis playlists'),
          ),
          heading(p.name, 'Playlist'),
          Wrap(
            children: [
              TextButton(
                onPressed: () async {
                  final n = await askName('Renombrar playlist', p.name);
                  if (n != null) await perform(() => c.renamePlaylist(p.id, n));
                },
                child: const Text('Renombrar'),
              ),
              TextButton(
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('¿Eliminar playlist?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancelar'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Eliminar'),
                        ),
                      ],
                    ),
                  );
                  if (yes == true) await perform(() => c.deletePlaylist(p.id));
                },
                child: const Text('Eliminar'),
              ),
            ],
          ),
          songList(c.playlistSongs),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading('Mi música', 'Tus favoritos y playlists'),
        const Text(
          'Favoritos',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        songList(c.favorites),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Playlists',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () async {
                final n = await askName('Nueva playlist');
                if (n != null) await perform(() => c.createPlaylist(n));
              },
            ),
          ],
        ),
        if (c.playlists.isEmpty)
          const Text(
            'Crea una playlist con el botón +.',
            style: TextStyle(color: muted),
          ),
        for (final p in c.playlists)
          Card(
            color: panel,
            child: ListTile(
              leading: const Icon(Icons.queue_music),
              title: Text(p.name),
              subtitle: Text('${p.count} canciones'),
              onTap: () => perform(() => c.showPlaylist(p.id)),
            ),
          ),
      ],
    );
  }

  Widget guest() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading('Tu cuenta', 'Inicia sesión para guardar tu música.'),
      FilledButton.icon(
        onPressed: authDialog,
        icon: const Icon(Icons.person),
        label: const Text('Entrar o registrarse'),
      ),
    ],
  );

  Widget sidebar() => Container(
    width: 230,
    color: const Color(0xFF111B2E),
    child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      children: [
        for (int i = 0; i < labels.length; i++)
          ListTile(
            selected: page == i && c.openPlaylist == null,
            selectedTileColor: panel,
            selectedColor: accent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            leading: Icon(icons[i]),
            title: Text(labels[i]),
            onTap: () => navigate(i),
          ),
        if (c.user != null) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 22, 16, 8),
            child: Text(
              'MIS PLAYLISTS',
              style: TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (final playlist in c.playlists)
            ListTile(
              leading: const Icon(Icons.queue_music),
              title: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: c.openPlaylist == playlist.id && page == 2,
              onTap: () {
                navigate(2);
                perform(() => c.showPlaylist(playlist.id));
              },
            ),
        ],
      ],
    ),
  );

  Widget profile() {
    if (c.user == null) return guest();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(c.user!['display_name'] as String, c.user!['email'] as String),
        TextButton.icon(
          onPressed: () async {
            final n = await askName(
              'Editar perfil',
              c.user!['display_name'] as String,
            );
            if (n != null) await perform(() => c.updateProfile(n));
          },
          icon: const Icon(Icons.edit),
          label: const Text('Editar nombre'),
        ),
        TextButton.icon(
          onPressed: () => perform(c.signOut),
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión'),
        ),
      ],
    );
  }

  Future<void> volumeSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                IconButton(
                  onPressed: () async {
                    await perform(c.toggleMute);
                    if (context.mounted) update(() {});
                  },
                  icon: Icon(c.muted ? Icons.volume_off : Icons.volume_up),
                ),
                Expanded(
                  child: Slider(
                    value: c.muted ? 0 : c.volume,
                    onChanged: (value) {
                      update(() {});
                      perform(() => c.setVolume(value)).then((_) {
                        if (context.mounted) update(() {});
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget playerBar() {
    final song = c.current;
    if (song == null) return const SizedBox.shrink();
    final total = c.duration.inMilliseconds > 0
        ? c.duration.inMilliseconds.toDouble()
        : 1.0;
    return Material(
      color: const Color(0xFF182338),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  cover(song, 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => perform(c.previous),
                    icon: const Icon(Icons.skip_previous),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => perform(c.toggle),
                    icon: Icon(
                      c.playing
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                      size: 36,
                      color: accent,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => perform(c.next),
                    icon: const Icon(Icons.skip_next),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => MediaQuery.sizeOf(context).width > 700
                        ? perform(c.toggleMute)
                        : volumeSheet(),
                    icon: Icon(c.muted ? Icons.volume_off : Icons.volume_up),
                  ),
                  if (MediaQuery.sizeOf(context).width > 700)
                    SizedBox(
                      width: 100,
                      child: Slider(
                        value: c.muted ? 0 : c.volume,
                        onChanged: (v) => perform(() => c.setVolume(v)),
                      ),
                    ),
                ],
              ),
              Row(
                children: [
                  Text(
                    musicTime(c.position),
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                  Expanded(
                    child: PlaybackSlider(
                      position: c.position,
                      total: total,
                      onSeek: (v) => perform(
                        () => c.seek(Duration(milliseconds: v.round())),
                      ),
                    ),
                  ),
                  Text(
                    musicTime(c.duration),
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final wide = MediaQuery.sizeOf(context).width >= 850;
      final content = c.loading
          ? const Center(child: CircularProgressIndicator())
          : c.error != null && c.songs.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(c.error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: c.initialize,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 32 : 16,
                vertical: 16,
              ),
              child: page < 2
                  ? catalog()
                  : page == 2
                  ? library()
                  : profile(),
            );
      return Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              Icon(Icons.graphic_eq, color: accent),
              SizedBox(width: 8),
              Text('Ritmo', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        body: Row(
          children: [
            if (wide) sidebar(),
            Expanded(child: content),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            playerBar(),
            if (!wide)
              NavigationBar(
                selectedIndex: page,
                onDestinationSelected: navigate,
                destinations: [
                  for (int i = 0; i < labels.length; i++)
                    NavigationDestination(
                      icon: Icon(icons[i]),
                      label: labels[i],
                    ),
                ],
              ),
          ],
        ),
      );
    },
  );
}
