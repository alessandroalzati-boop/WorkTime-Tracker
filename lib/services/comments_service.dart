
import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class CommentsService {
  CommentsService._();

  static final CommentsService instance = CommentsService._();

  Future<File> get _file async {
    final directory = await getDatabasesPath();

    return File(
      join(directory, 'worktime_comments.json'),
    );
  }

  Future<Map<String, String>> getAllComments() async {
    final file = await _file;

    if (!await file.exists()) {
      return {};
    }

    try {
      final content = await file.readAsString();

      if (content.trim().isEmpty) {
        return {};
      }

      final decoded = jsonDecode(content);

      if (decoded is! Map) {
        return {};
      }

      return decoded.map(
        (key, value) => MapEntry(
          key.toString(),
          value.toString(),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveComment(int workDayId, String comment) async {
    final comments = await getAllComments();

    final key = workDayId.toString();
    final cleanedComment = comment.trim();

    if (cleanedComment.isEmpty) {
      comments.remove(key);
    } else {
      comments[key] = cleanedComment;
    }

    await _write(comments);
  }

  Future<void> deleteComment(int workDayId) async {
    final comments = await getAllComments();

    comments.remove(workDayId.toString());

    await _write(comments);
  }

  Future<void> _write(Map<String, String> comments) async {
    final file = await _file;

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(comments),
      flush: true,
    );
  }
}
