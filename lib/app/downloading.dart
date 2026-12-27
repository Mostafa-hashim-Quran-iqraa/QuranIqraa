/// The server says no: asking again does not change it.
class Refused implements Exception {
  const Refused(this.status);

  final int status;

  @override
  String toString() => 'HTTP $status';
}

/// Waited before each new try of a download that was cut.
const retryDelays = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
];

/// Runs [get] until it ends well, as the phone may cut the connection when its
/// screen goes off. Gives up after [delays], which start over when [size] says
/// that a try brought something, or once it is not [wanted].
Future<void> keepTrying(
  Future<void> Function() get, {
  required bool Function() wanted,
  List<Duration> delays = retryDelays,
  Future<int> Function()? size,
}) async {
  var tries = 0;
  while (true) {
    final had = await size?.call() ?? 0;
    try {
      return await get();
    } on Refused {
      rethrow;
    } on Exception {
      if ((await size?.call() ?? 0) > had) tries = 0;
      if (tries >= delays.length || !wanted()) rethrow;
      await Future<void>.delayed(delays[tries++]);
      if (!wanted()) rethrow;
    }
  }
}
