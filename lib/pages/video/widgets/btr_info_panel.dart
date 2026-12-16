import 'package:PiliPlus/services/thread_ripper/network_stats.dart';
import 'package:material_ui/material_ui.dart';

/// The stream is subscribed only while the playback info dialog is visible.
class BtrInfoPanel extends StatelessWidget {
  const BtrInfoPanel({super.key, required this.read});

  final RipperStats? Function() read;

  static String _speed(double bps) => bps >= 1048576
      ? '${(bps / 1048576).toStringAsFixed(2)} MiB/s'
      : '${(bps / 1024).toStringAsFixed(0)} KiB/s';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    Widget line(String name, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(name, style: label)),
          Flexible(child: Text(value, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
    return StreamBuilder<int>(
      stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
      builder: (context, _) {
        final stats = read();
        if (stats == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_outlined, size: 18, color: colors.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('BTR 多线程加速', style: theme.textTheme.titleSmall),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _speed(stats.bytesPerSecond),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 8),
              if (stats.videoBitrate > 0)
                line(
                  '视频码率',
                  '${(stats.videoBitrate / 1e6).toStringAsFixed(2)} Mbit/s',
                ),
              line('缓冲领先', '${stats.ahead.toStringAsFixed(1)} 秒'),
              line('活动请求 / 上限', '${stats.active} / ${stats.limit}'),
              line('成功节点 / 候选', '${stats.successful} / ${stats.candidates}'),
              line(
                '分块重复流量',
                '${(stats.duplicateRatio * 100).toStringAsFixed(1)}%',
              ),
              if (stats.pieceBytes > 0)
                line('视频分块', '${(stats.pieceBytes / 1024).ceil()} KiB'),
              if (stats.nodes.isNotEmpty) const Divider(height: 20),
              for (final node in stats.nodes) ...[
                Text(
                  node.host,
                  style: theme.textTheme.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                line('${node.active} 个请求', _speed(node.bytesPerSecond)),
                const SizedBox(height: 4),
              ],
            ],
          ),
        );
      },
    );
  }
}
