import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class CctvScreen extends StatelessWidget {
  const CctvScreen({super.key});

  static const cameras = [
    (
      'Sungai Bugangan',
      'ST-BUGANGAN',
      'http://192.168.1.251:8888/dahua/index.m3u8'
    ),
    (
      'Sungai Trimulyo',
      'ST-TRIMULYO',
      String.fromEnvironment('CCTV_TRIMULYO_URL')
    ),
    (
      'Sungai Ahmad Dahlan',
      'ST-AHMAD-DAHLAN',
      String.fromEnvironment('CCTV_AHMAD_DAHLAN_URL',
          defaultValue: 'http://192.168.1.251:8888/ahmaddahlan/index.m3u8')
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('CCTV sungai')),
        body: SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(8),
                child: Flex(
                  direction:
                      MediaQuery.orientationOf(context) == Orientation.landscape
                          ? Axis.horizontal
                          : Axis.vertical,
                  children: [
                    for (final (name, stationId, url) in cameras)
                      Expanded(
                          child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      child: Text('$name  /  $stationId',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall)),
                                  Expanded(
                                      child: ColoredBox(
                                          color: Colors.black87,
                                          child: Center(
                                              child: url.isEmpty
                                                  ? const Text(
                                                      'Kamera belum dikonfigurasi',
                                                      style: TextStyle(
                                                          color:
                                                              Colors.white70))
                                                  : _CameraPlayer(
                                                      uri: Uri.parse(url))))),
                                ],
                              ))),
                  ],
                ))),
      );
}

class _CameraPlayer extends StatefulWidget {
  final Uri uri;
  const _CameraPlayer({required this.uri});
  @override
  State<_CameraPlayer> createState() => _CameraPlayerState();
}

class _CameraPlayerState extends State<_CameraPlayer> {
  late final player = VideoPlayerController.networkUrl(widget.uri);
  late final Future<void> ready = start();
  Future<void> start() async {
    await player.initialize().timeout(const Duration(seconds: 30));
    if (mounted) await player.play();
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
      future: ready,
      builder: (context, snapshot) {
        const error = Text(
            'Video tidak tersedia. Periksa IP laptop dan relay, lalu kembali untuk mencoba lagi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70));
        if (snapshot.hasError) return error;
        if (snapshot.connectionState != ConnectionState.done)
          return const CircularProgressIndicator();
        return ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: player,
            builder: (context, value, _) => value.hasError
                ? error
                : AspectRatio(
                    aspectRatio: value.aspectRatio,
                    child: VideoPlayer(player)));
      });
}
