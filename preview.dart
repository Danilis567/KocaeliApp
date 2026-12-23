import 'dart:io';

Future<void> main(List<String> args) async {
  final root = Directory(args.isEmpty ? 'build/web' : args[0]).absolute;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
  print('Preview: http://localhost:8080');
  await for (final request in server) {
    final path = request.uri.path == '/'
        ? 'index.html'
        : request.uri.path.substring(1);
    final file = File('${root.path}/${path.replaceAll('..', '')}');
    if (await file.exists()) {
      final ext = path.split('.').last;
      final types = {
        'html': 'text/html',
        'js': 'application/javascript',
        'json': 'application/json',
        'wasm': 'application/wasm',
        'css': 'text/css',
        'png': 'image/png',
        'ttf': 'font/ttf',
      };
      request.response.headers.set(
        'Content-Type',
        types[ext] ?? 'application/octet-stream',
      );
      request.response.headers.set('Cache-Control', 'no-cache');
      await request.response.addStream(file.openRead());
    } else {
      request.response.statusCode = 404;
    }
    await request.response.close();
  }
}
