import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'appwrite_config.dart';

class NoteService {
  final Client _client = getClient();
  late final Databases _databases;

  NoteService() {
    _databases = Databases(_client);
  }

  // Get all notes, potentially filtered by userId
  Future<List<Document>> getNotes({String? userId}) async {
    try {
      // Attempt queries against multiple possible user field names to be
      // resilient to differing collection schemas (user_id vs userId).
      // Do not query against collection attributes that may not exist (e.g. 'createdAt').
      // We'll sort client-side by document metadata (`$createdAt`).
      final List<String> baseSort = [];

      // Helper to build queries with a given user field name
      List<String> buildQueries(String? fieldName) {
        final q = <String>[];
        if (userId != null && fieldName != null) {
          q.add(Query.equal(fieldName, userId));
        }
        q.addAll(baseSort);
        return q;
      }

      // Helper to sort documents by metadata `$createdAt` descending
      List<Document> sortByCreatedAtDesc(List<Document> docs) {
        docs.sort((a, b) {
          try {
            final da = DateTime.parse(a.$createdAt);
            final db = DateTime.parse(b.$createdAt);
            return db.compareTo(da);
          } catch (_) {
            return 0;
          }
        });
        return docs;
      }

      // Try preferred: 'userId' (your collection uses camelCase)
      try {
        final response = await _databases.listDocuments(
          databaseId: dotenv.env['APPWRITE_DATABASE_ID']!,
          collectionId: dotenv.env['APPWRITE_COLLECTION_ID']!,
          queries: buildQueries('userId'),
        );
        return sortByCreatedAtDesc(response.documents);
      } on AppwriteException catch (e) {
        // If attribute not found, retry with alternative field name 'user_id'
        debugPrint('Query with "userId" failed: $e');
        if (e.code == 400 &&
            e.message != null &&
            e.message!.contains('Attribute not found')) {
          try {
            final response = await _databases.listDocuments(
              databaseId: dotenv.env['APPWRITE_DATABASE_ID']!,
              collectionId: dotenv.env['APPWRITE_COLLECTION_ID']!,
              queries: buildQueries('user_id'),
            );
            return sortByCreatedAtDesc(response.documents);
          } on AppwriteException catch (e2) {
            debugPrint('Query with "user_id" also failed: $e2');
            // Fall through to a no-filter query below
          }
        } else {
          rethrow;
        }
      }

      // If both filtered attempts failed or userId not provided, fetch without filter
      final fallback = await _databases.listDocuments(
        databaseId: dotenv.env['APPWRITE_DATABASE_ID']!,
        collectionId: dotenv.env['APPWRITE_COLLECTION_ID']!,
      );
      // Sort fallback client-side by metadata $createdAt descending
      return sortByCreatedAtDesc(fallback.documents);
    } catch (e) {
      debugPrint('Error getting notes: $e');
      rethrow;
    }
  }

  // Create a new note
  Future<Document> createNote(Map<String, dynamic> data) async {
    try {
      // Normalize keys and ensure required fields exist for the collection.
      final normalized = Map<String, dynamic>.from(data);

      // Ensure user id is present in both common variants to match schemas
      if (normalized.containsKey('userId') &&
          !normalized.containsKey('user_id')) {
        normalized['user_id'] = normalized['userId'];
      }
      if (normalized.containsKey('user_id') &&
          !normalized.containsKey('userId')) {
        normalized['userId'] = normalized['user_id'];
      }

      // Ensure a 'title' exists (some collections may require it)
      if (!normalized.containsKey('title') ||
          (normalized['title']?.toString().trim().isEmpty ?? true)) {
        final text = normalized['text']?.toString() ?? '';
        final derived = text.trim().isEmpty
            ? 'Untitled'
            : (text.trim().split('\n').first);
        normalized['title'] = derived.length > 60
            ? derived.substring(0, 60)
            : derived;
      }
      
        // Ensure the collection-required 'content' field exists (some schemas use 'content' instead of 'text')
        if (!normalized.containsKey('content') || (normalized['content']?.toString().trim().isEmpty ?? true)) {
          normalized['content'] = normalized['text']?.toString() ?? '';
        }

      // Build note data to match your Appwrite collection schema exactly.
      // Do NOT send createdAt/updatedAt — Appwrite will generate those metadata fields.
      final noteData = <String, dynamic>{
        'title': normalized['title']?.toString() ?? '',
        'content': normalized['content']?.toString() ?? '',
        'userId': normalized['userId']?.toString() ?? normalized['user_id']?.toString(),
      };

      // Create a document in the database
      // If we have a userId, set document permissions so only the owner can access it.
      final String? ownerId = noteData['userId']?.toString();
      final List<String>? permissions = (ownerId != null && ownerId.isNotEmpty)
          ? [
              Permission.read(Role.user(ownerId)),
              Permission.update(Role.user(ownerId)),
              Permission.delete(Role.user(ownerId)),
            ]
          : null;

      final response = await _databases.createDocument(
        databaseId: dotenv.env['APPWRITE_DATABASE_ID']!,
        collectionId: dotenv.env['APPWRITE_COLLECTION_ID']!,
        documentId: ID.unique(), // Generate a unique ID
        data: noteData,
        permissions: permissions,
      );

      return response;
    } catch (e) {
      debugPrint('Error creating note: $e');
      rethrow;
    }
  }

  // Delete a note by ID
  Future<bool> deleteNote(String noteId) async {
    try {
      // Delete the document with the specified ID
      await _databases.deleteDocument(
        databaseId: dotenv.env['APPWRITE_DATABASE_ID']!,
        collectionId: dotenv.env['APPWRITE_COLLECTION_ID']!,
        documentId: noteId,
      );

      return true;
    } catch (e) {
      debugPrint('Error deleting note: $e');
      rethrow;
    }
  }

  // Update an existing note
  Future<Document> updateNote(String noteId, Map<String, dynamic> data) async {
    try {
      // Only send attributes that exist in the collection schema: title, content, userId.
      final noteData = <String, dynamic>{};
      if (data.containsKey('title')) noteData['title'] = data['title'];
      if (data.containsKey('content')) noteData['content'] = data['content'];
      if (data.containsKey('userId')) noteData['userId'] = data['userId'];

      // Update the document in the database
      final response = await _databases.updateDocument(
        databaseId: dotenv.env['APPWRITE_DATABASE_ID']!,
        collectionId: dotenv.env['APPWRITE_COLLECTION_ID']!,
        documentId: noteId,
        data: noteData,
      );

      return response;
    } catch (e) {
      debugPrint('Error updating note: $e');
      rethrow;
    }
  }
}
