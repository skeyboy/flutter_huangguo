import 'dart:async';

import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'player_keys.dart';
import 'player_session.dart';

/// 右侧可折叠选集抽屉：当前集高亮、未锁定可点、锁定置灰。
class EpisodePanel extends StatelessWidget {
  const EpisodePanel({
    super.key,
    required this.session,
    required this.t,
    required this.onClose,
    this.width = 300,
  });

  final PlayerSession session;
  final Translations t;
  final VoidCallback onClose;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session.metadataListenable,
      builder: (context, _) {
        final episodes = session.episodes;
        return Container(
          key: PlayerKeys.episodePanel,
          width: width,
          color: AppColors.stageElevated,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 52,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Text(
                        episodes.isEmpty
                            ? t.desktop.episodes
                            : '${t.desktop.episodes} (${episodes.length})',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        key: PlayerKeys.episodePanelClose,
                        tooltip: t.desktop.episodes,
                        onPressed: onClose,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        color: Colors.white70,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
              Expanded(
                child: episodes.isEmpty
                    ? Center(
                        child: session.detailLoading
                            ? CircularProgressIndicator(
                                color: AppColors.brand,
                                strokeWidth: 2.5,
                              )
                            : Text(
                                t.desktop.noEpisodes,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white54,
                                ),
                              ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.2,
                        ),
                        itemCount: episodes.length,
                        itemBuilder: (context, index) {
                          final ep = episodes[index];
                          return _EpisodeTile(
                            epNum: ep.epNum,
                            title: ep.title,
                            current: ep.epNum == session.ep,
                            locked: ep.locked,
                            onTap: () => unawaited(
                              session.playEpisode(ep.epNum),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.epNum,
    required this.title,
    required this.current,
    required this.locked,
    required this.onTap,
  });

  final int epNum;
  final String? title;
  final bool current;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final background = current
        ? AppColors.brand
        : (locked
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white.withValues(alpha: 0.10));
    final foreground = current
        ? Colors.white
        : (locked
            ? Colors.white.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.88));

    return Tooltip(
      message: title ?? '$epNum',
      child: Material(
      key: PlayerKeys.episodeTile(epNum),
      color: background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: locked ? null : onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$epNum',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
              if (locked)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 11,
                    color: foreground,
                  ),
                )
              else if (current)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 12,
                    color: foreground,
                  ),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
