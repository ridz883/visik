import 'dart:async';

import 'package:flutter/material.dart';

import '../models/track.dart';
import '../services/api_service.dart';
import '../services/audio_handler.dart';
import '../services/library_service.dart';
import '../theme.dart';
import '../widgets/track_tile.dart';

/// Pencarian lagu/artis dengan debounce ~500 ms.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.api,
    required this.audio,
    required this.library,
  });

  final ApiService api;
  final VosikAudioHandler audio;
  final LibraryService library;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<Track> _results = [];
  bool _loading = false;
  bool _hasSearched = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
        _hasSearched = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _search(trimmed);
    });
  }

  Future<void> _search(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await widget.api.search(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
        _hasSearched = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasSearched = true;
        _error = '$e';
      });
    }
  }

  Future<void> _playTrack(Track track) async {
    await widget.audio.playTrack(track, queue: _results);
    await widget.library.addToHistory(track);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _controller,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari lagu, artis...',
                hintStyle: const TextStyle(color: VosikTheme.kTextSecondary),
                prefixIcon: const Icon(
                  Icons.search,
                  color: VosikTheme.kTextSecondary,
                ),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(
                          Icons.clear,
                          color: VosikTheme.kTextSecondary,
                        ),
                        onPressed: () {
                          _controller.clear();
                          _onQueryChanged('');
                        },
                      ),
                filled: true,
                fillColor: VosikTheme.kCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(color: VosikTheme.kAccent),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Pencarian gagal: $_error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: VosikTheme.kTextSecondary),
          ),
        ),
      );
    }
    if (!_hasSearched) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search, color: VosikTheme.kTextSecondary, size: 48),
            SizedBox(height: 12),
            Text(
              'Cari lagu, artis...',
              style: TextStyle(color: VosikTheme.kTextSecondary, fontSize: 15),
            ),
          ],
        ),
      );
    }
    if (_results.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada hasil.',
          style: TextStyle(color: VosikTheme.kTextSecondary, fontSize: 15),
        ),
      );
    }
    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final track = _results[index];
        return TrackTile(track: track, onTap: () => _playTrack(track));
      },
    );
  }
}
