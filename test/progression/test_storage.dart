import 'dart:async';
import 'dart:io';
import 'package:time_skip/services/save_service.dart';

class MemoryStorage implements SaveStorage {
  String? value;
  int writes = 0;
  bool failWrite = false, failRead = false, throwAfterWrite = false;
  Completer<void>? gate;
  @override
  Future<String?> read() async {
    if (failRead) throw const FileSystemException('read failure');
    return value;
  }

  @override
  Future<void> write(String data) async {
    await gate?.future;
    if (failWrite) throw const FileSystemException('write failure');
    value = data;
    writes++;
    if (throwAfterWrite) {
      throw const FileSystemException('ambiguous acknowledgement');
    }
  }
}

class FileTestStorage implements SaveStorage {
  FileTestStorage(this.file);
  final File file;
  @override
  Future<String?> read() async =>
      await file.exists() ? file.readAsString() : null;
  @override
  Future<void> write(String data) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(data, flush: true);
    await temporary.rename(file.path);
  }
}
