import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/utils/file_types.dart';

/// Called once a camera upload has fully arrived. [tempFile] is a `.tmp` file
/// in the staging folder; the handler renames it and registers it.
typedef FtpFileHandler = Future<void> Function(File tempFile, String originalName);

/// A tiny FTP server that understands exactly what cameras need: login,
/// passive/active data connections and `STOR`. Everything else is answered
/// with harmless stubs.
class EmbeddedFtpServer {
  EmbeddedFtpServer({
    required this.port,
    required this.username,
    required this.password,
    required this.tempDir,
    required this.onFile,
    this.onLog,
    this.onClientCount,
  });

  final int port;
  final String username;
  final String password;
  final Directory tempDir;
  final FtpFileHandler onFile;
  final void Function(String message)? onLog;
  final void Function(int clients)? onClientCount;

  ServerSocket? _server;
  final Set<_FtpSession> _sessions = {};

  bool get isRunning => _server != null;

  Future<void> start() async {
    if (_server != null) return;
    final server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
    _server = server;
    server.listen(
      (socket) {
        final session = _FtpSession(this, socket);
        _sessions.add(session);
        onClientCount?.call(_sessions.length);
        unawaited(
          session.run().whenComplete(() {
            _sessions.remove(session);
            onClientCount?.call(_sessions.length);
          }),
        );
      },
      onError: (Object error) => log('Server error: $error'),
    );
    log('Listening on port $port');
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close();
    for (final session in _sessions.toList()) {
      session.close();
    }
    _sessions.clear();
    log('Server stopped');
  }

  void log(String message) => onLog?.call(message);
}

class _ActiveTarget {
  const _ActiveTarget(this.host, this.port);

  final String host;
  final int port;
}

class _FtpSession {
  _FtpSession(this._server, this._socket);

  final EmbeddedFtpServer _server;
  final Socket _socket;

  bool _authenticated = false;
  String? _user;
  ServerSocket? _passive;
  _ActiveTarget? _active;

  void close() => _socket.destroy();

  Future<void> run() async {
    _reply(220, 'DSLR Bridge FTP ready');
    try {
      final lines = _socket
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter());
      // Commands are handled one at a time, in order.
      await for (final line in lines) {
        final keepGoing = await _handle(line.trim());
        if (!keepGoing) break;
      }
    } catch (error) {
      _server.log('Connection error: $error');
    } finally {
      await _closePassive();
      _socket.destroy();
    }
  }

  void _reply(int code, String text) {
    try {
      _socket.write('$code $text\r\n');
    } catch (_) {
      // Socket closed.
    }
  }

  Future<bool> _handle(String line) async {
    if (line.isEmpty) return true;
    final space = line.indexOf(' ');
    final command = (space == -1 ? line : line.substring(0, space)).toUpperCase();
    final arg = space == -1 ? '' : line.substring(space + 1).trim();

    switch (command) {
      case 'USER':
        _user = arg;
        _reply(331, 'Password required');
        return true;
      case 'PASS':
        if (_user == _server.username && arg == _server.password) {
          _authenticated = true;
          _reply(230, 'Logged in');
          _server.log('Camera logged in');
        } else {
          _reply(530, 'Login incorrect');
          _server.log('Rejected login for "$_user"');
        }
        return true;
      case 'QUIT':
        _reply(221, 'Goodbye');
        await _socket.flush();
        return false;
      case 'SYST':
        _reply(215, 'UNIX Type: L8');
        return true;
      case 'FEAT':
        _socket.write('211-Features:\r\n PASV\r\n EPSV\r\n SIZE\r\n211 End\r\n');
        return true;
      case 'NOOP':
      case 'OPTS':
        _reply(200, 'OK');
        return true;
    }

    if (!_authenticated) {
      _reply(530, 'Please log in first');
      return true;
    }

    switch (command) {
      case 'PWD':
      case 'XPWD':
        _reply(257, '"/" is the current directory');
      case 'CWD':
      case 'CDUP':
        _reply(250, 'Directory changed');
      case 'TYPE':
      case 'MODE':
      case 'STRU':
        _reply(200, 'OK');
      case 'PASV':
        await _enterPassive(extended: false);
      case 'EPSV':
        await _enterPassive(extended: true);
      case 'PORT':
        _setActive(arg);
      case 'STOR':
      case 'APPE':
        await _store(arg);
      case 'LIST':
      case 'NLST':
      case 'MLSD':
        await _emptyListing();
      case 'MKD':
      case 'XMKD':
        _reply(257, '"/${arg.replaceAll('"', '')}" created');
      case 'RMD':
      case 'DELE':
        _reply(250, 'OK');
      case 'SIZE':
      case 'MDTM':
      case 'RETR':
        _reply(550, 'File not available');
      case 'RNFR':
      case 'REST':
        _reply(350, 'OK');
      case 'RNTO':
        _reply(250, 'OK');
      case 'ABOR':
        _reply(226, 'OK');
      default:
        _reply(502, 'Command not implemented');
    }
    return true;
  }

  // ---- data connections ---------------------------------------------------

  Future<void> _enterPassive({required bool extended}) async {
    await _closePassive();
    _active = null;
    final passive = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    _passive = passive;
    final port = passive.port;
    if (extended) {
      _reply(229, 'Entering Extended Passive Mode (|||$port|)');
    } else {
      final ip = _socket.address.address.split('.').join(',');
      _reply(227, 'Entering Passive Mode ($ip,${port >> 8},${port & 0xFF})');
    }
  }

  void _setActive(String arg) {
    final parts = arg.split(',').map((e) => int.tryParse(e.trim())).toList();
    if (parts.length != 6 || parts.contains(null)) {
      _reply(501, 'Bad PORT argument');
      return;
    }
    unawaited(_closePassive());
    _active = _ActiveTarget(
      parts.sublist(0, 4).join('.'),
      parts[4]! * 256 + parts[5]!,
    );
    _reply(200, 'PORT command successful');
  }

  Future<Socket> _openData() async {
    final passive = _passive;
    if (passive != null) {
      try {
        return await passive.first.timeout(const Duration(seconds: 15));
      } finally {
        await _closePassive();
      }
    }
    final active = _active;
    if (active != null) {
      return Socket.connect(
        active.host,
        active.port,
        timeout: const Duration(seconds: 10),
      );
    }
    throw StateError('No data connection was negotiated');
  }

  Future<void> _closePassive() async {
    final passive = _passive;
    _passive = null;
    try {
      await passive?.close();
    } catch (_) {
      // Ignore.
    }
  }

  Future<void> _emptyListing() async {
    _reply(150, 'Here comes the directory listing');
    try {
      final data = await _openData();
      await data.close();
      data.destroy();
      _reply(226, 'Directory send OK');
    } catch (_) {
      _reply(425, "Can't open data connection");
    }
  }

  // ---- STOR ---------------------------------------------------------------

  Future<void> _store(String arg) async {
    final name = sanitizeFileName(arg.split(RegExp(r'[\\/]')).last);
    _reply(150, 'Ready to receive $name');

    Socket data;
    try {
      data = await _openData();
    } catch (_) {
      _reply(425, "Can't open data connection");
      return;
    }

    final temp = File(
      '${_server.tempDir.path}/${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    final sink = temp.openWrite();
    try {
      await sink.addStream(data);
      await sink.flush();
      await sink.close();
    } catch (error) {
      try {
        await sink.close();
      } catch (_) {
        // Ignore.
      }
      data.destroy();
      _deleteQuietly(temp);
      _server.log('Transfer of $name aborted: $error');
      _reply(426, 'Transfer aborted');
      return;
    }
    data.destroy();

    try {
      // Only acknowledge once the file is safely staged: 226 = transfer done.
      await _server.onFile(temp, name);
      _reply(226, 'Transfer complete');
    } catch (error) {
      _deleteQuietly(temp);
      _server.log('Could not stage $name: $error');
      _reply(451, 'Local error while saving the file');
    }
  }

  void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Ignore.
    }
  }
}
