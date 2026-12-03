import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/track.dart';
import '../theme.dart';

/// Satu rak (shelf) home: judul tebal + daftar kartu horizontal.
class ShelfSection extends StatelessWidget {
  const ShelfSection({
    super.key,
    required this.title,
    required this.tracks,
    required this.onTap,
  });

  final String title;
  final List<Track> tracks;
  final void Function(Track track) onTap;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Text(
            title,
            style: const TextStyle(
              color: VosikTheme.kTextPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: tracks.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final track = tracks[index];
              return _ShelfCard(track: track, onTap: () => onTap(track));
            },
          ),
        ),
      ],
    );
  }
}

class _ShelfCard extends StatelessWidget {
  const _ShelfCard({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 140,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 140,
                height: 140,
                child: track.thumbnail.isEmpty
                    ? Container(
                        color: VosikTheme.kCard,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.music_note,
                          color: VosikTheme.kTextSecondary,
                          size: 40,
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: track.thumbnail,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: VosikTheme.kCard,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.music_note,
                            color: VosikTheme.kTextSecondary,
                            size: 40,
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: VosikTheme.kCard,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.music_note,
                            color: VosikTheme.kTextSecondary,
                            size: 40,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              track.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: VosikTheme.kTextPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: VosikTheme.kTextSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
