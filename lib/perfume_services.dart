import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class PerfumeServices {
  static final FirebaseFirestore _database = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  static Stream<QuerySnapshot<Map<String, dynamic>>> products() => _database
      .collection('products')
      .orderBy('createdAt', descending: true)
      .snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> banners() =>
      _database.collection('banners').orderBy('position').snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> posts() => _database
      .collection('posts')
      .orderBy('createdAt', descending: true)
      .snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> notifications() =>
      _database
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> customers() =>
      _database.collection('users').snapshots();

  static Future<String> uploadImage(XFile image, String folder) async {
    final Uint8List bytes = await image.readAsBytes();
    final String extension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';
    final String path =
        '$folder/${DateTime.now().microsecondsSinceEpoch}.$extension';
    final Reference reference = _storage.ref(path);
    await reference.putData(
      bytes,
      SettableMetadata(contentType: image.mimeType ?? 'image/jpeg'),
    );
    return reference.getDownloadURL();
  }

  static Future<String> uploadReleaseFile(PlatformFile file) async {
    if (file.extension?.toLowerCase() != 'apk') {
      throw StateError('اختر ملف APK صالحًا.');
    }
    final int? size = await file.length();
    if (size == null || size > 100 * 1024 * 1024) {
      throw StateError('حجم ملف التحديث غير صالح أو يتجاوز 100 ميغابايت.');
    }
    final String name = '${DateTime.now().microsecondsSinceEpoch}_${file.name}';
    final Reference reference = _storage.ref('releases/$name');
    await reference.putData(
      await file.readAsBytes(),
      SettableMetadata(contentType: 'application/vnd.android.package-archive'),
    );
    return reference.getDownloadURL();
  }

  static Future<void> addProduct({
    required String name,
    required String description,
    required int price,
    required String imageUrl,
  }) async {
    await _database.collection('products').add({
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> addBanner({
    required String imageUrl,
    required int position,
  }) async {
    await _database.collection('banners').add({
      'imageUrl': imageUrl,
      'position': position,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> addPost({
    required String title,
    required String body,
    String? imageUrl,
  }) async {
    await _database.collection('posts').add({
      'title': title,
      'body': body,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteProduct({
    required String productId,
    String? imageUrl,
  }) async {
    await _deleteStoredImage(imageUrl);
    await _database.collection('products').doc(productId).delete();
  }

  static Future<void> deleteBanner({
    required String bannerId,
    String? imageUrl,
  }) async {
    await _deleteStoredImage(imageUrl);
    await _database.collection('banners').doc(bannerId).delete();
  }

  static Future<void> deletePost({
    required String postId,
    String? imageUrl,
  }) async {
    await _deleteStoredImage(imageUrl);
    await _database.collection('posts').doc(postId).delete();
  }

  static Future<void> _deleteStoredImage(String? imageUrl) async {
    if (imageUrl == null || imageUrl.isEmpty) return;
    final Uri? uri = Uri.tryParse(imageUrl);
    if (uri == null ||
        !const {
          'firebasestorage.googleapis.com',
          'firebasestorage.app',
        }.contains(uri.host)) {
      return;
    }
    await _storage.refFromURL(imageUrl).delete();
  }

  static Future<void> publishNotification({
    required String title,
    required String body,
    required String adminEmail,
  }) async {
    await _database.collection('notifications').add({
      'title': title,
      'body': body,
      'senderEmail': adminEmail,
      'deliveryStatus': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> publishRelease({
    required String latestVersion,
    required String minimumVersion,
    required String downloadUrl,
    required String releaseNotes,
    required String adminEmail,
  }) async {
    await _database.collection('app_config').doc('release').set({
      'latestVersion': latestVersion,
      'minimumVersion': minimumVersion,
      'downloadUrl': downloadUrl,
      'releaseNotes': releaseNotes,
      'updatedBy': adminEmail,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
