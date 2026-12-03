import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/track.dart';
import '../theme.dart';

/// Satu baris lagu: thumbnail, judul, "artis • durasi", dan trailing opsional
/// (misalnya tombol like).
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.trailing,
    this.showThumbnail = true,
  });

  final Track track;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showThumbnail;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: showThumbnail ? _Thumbnail(url: track.thumbnail) : null,
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: VosikTheme.kTextPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        '${track.artist} • ${VosikTheme.formatDuration(track.duration)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: VosikTheme.kTextSecondary, fontSize: 13),
      ),
      trailing: trailing,
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 56,
        height: 56,
        child: url.isEmpty
            ? const _PlaceholderArtwork()
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (context, url) => const _PlaceholderArtwork(),
                errorWidget: (context, url, error) =>
                    const _PlaceholderArtwork(),
              ),
      ),
    );
  }
}

class _PlaceholderArtwork extends StatelessWidget {
  const _PlaceholderArtwork();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: VosikTheme.kCard,
      alignment: Alignment.center,
      child: const Icon(
        Icons.music_note,
        color: VosikTheme.kTextSecondary,
        size: 28,
      ),
    );
  }
}
