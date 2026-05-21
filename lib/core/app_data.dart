import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUser {
  final String id;
  final String email;
  final String name;
  final String phone;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.phone,
    required this.createdAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      createdAt: _toDateTime(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phone,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class ComponentItem {
  final String id;
  final String name;
  final String description;
  final String code;
  final String category;
  final String createdBy;
  final String createdById;
  final DateTime createdAt;
  final bool isActive;

  const ComponentItem({
    required this.id,
    required this.name,
    required this.description,
    required this.code,
    required this.category,
    required this.createdBy,
    required this.createdById,
    required this.createdAt,
    this.isActive = true,
  });

  factory ComponentItem.fromJson(Map<String, dynamic> json) {
    return ComponentItem(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      code: json['code'] as String? ?? '',
      category: json['category'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      createdById: json['createdById'] as String? ?? '',
      createdAt: _toDateTime(json['createdAt']),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'code': code,
      'category': category,
      'createdBy': createdBy,
      'createdById': createdById,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
    };
  }
}

class DraftItem {
  final String id;
  /// Composite image shown in lists (original + zone + arrow + detail).
  final String filePath;
  final String? componentId;
  final String? componentName;
  final String? description;
  final int qualityStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDraft;
  final bool hasZonePreview;
  final String? originalFilePath;
  final String? detailFilePath;
  final double? cropLeft;
  final double? cropTop;
  final double? cropWidth;
  final double? cropHeight;

  const DraftItem({
    required this.id,
    required this.filePath,
    this.componentId,
    this.componentName,
    this.description,
    this.qualityStatus = 4,
    required this.createdAt,
    required this.updatedAt,
    this.isDraft = true,
    this.hasZonePreview = false,
    this.originalFilePath,
    this.detailFilePath,
    this.cropLeft,
    this.cropTop,
    this.cropWidth,
    this.cropHeight,
  });

  factory DraftItem.fromJson(Map<String, dynamic> json) {
    return DraftItem(
      id: json['id'] as String,
      filePath: json['filePath'] as String,
      componentId: json['componentId'] as String?,
      componentName: json['componentName'] as String?,
      description: json['description'] as String?,
      qualityStatus: _normalizeQuality(json['qualityStatus'] as int?),
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
      isDraft: json['isDraft'] as bool? ?? true,
      hasZonePreview: json['hasZonePreview'] as bool? ?? false,
      originalFilePath: json['originalFilePath'] as String?,
      detailFilePath: json['detailFilePath'] as String?,
      cropLeft: (json['cropLeft'] as num?)?.toDouble(),
      cropTop: (json['cropTop'] as num?)?.toDouble(),
      cropWidth: (json['cropWidth'] as num?)?.toDouble(),
      cropHeight: (json['cropHeight'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'componentId': componentId,
      'componentName': componentName,
      'description': description,
      'qualityStatus': qualityStatus,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isDraft': isDraft,
      'hasZonePreview': hasZonePreview,
      if (originalFilePath != null) 'originalFilePath': originalFilePath,
      if (detailFilePath != null) 'detailFilePath': detailFilePath,
      if (cropLeft != null) 'cropLeft': cropLeft,
      if (cropTop != null) 'cropTop': cropTop,
      if (cropWidth != null) 'cropWidth': cropWidth,
      if (cropHeight != null) 'cropHeight': cropHeight,
    };
  }

  Rect? get cropRect {
    if (cropLeft == null || cropTop == null || cropWidth == null || cropHeight == null) {
      return null;
    }
    return Rect.fromLTWH(cropLeft!, cropTop!, cropWidth!, cropHeight!);
  }

  DraftItem copyWith({
    String? id,
    String? filePath,
    String? componentId,
    String? componentName,
    String? description,
    int? qualityStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDraft,
    bool? hasZonePreview,
    String? originalFilePath,
    String? detailFilePath,
    double? cropLeft,
    double? cropTop,
    double? cropWidth,
    double? cropHeight,
  }) {
    return DraftItem(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      componentId: componentId ?? this.componentId,
      componentName: componentName ?? this.componentName,
      description: description ?? this.description,
      qualityStatus: qualityStatus ?? this.qualityStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDraft: isDraft ?? this.isDraft,
      hasZonePreview: hasZonePreview ?? this.hasZonePreview,
      originalFilePath: originalFilePath ?? this.originalFilePath,
      detailFilePath: detailFilePath ?? this.detailFilePath,
      cropLeft: cropLeft ?? this.cropLeft,
      cropTop: cropTop ?? this.cropTop,
      cropWidth: cropWidth ?? this.cropWidth,
      cropHeight: cropHeight ?? this.cropHeight,
    );
  }

  String get qualityLabel {
    switch (qualityStatus) {
      case 4:
        return 'Bonne';
      case 5:
        return 'Mauvaise';
      default:
        return 'Bonne';
    }
  }
}

class PhotoRecord {
  final String id;
  final String filePath;
  final String componentId;
  final String componentName;
  final String description;
  final int qualityStatus;
  final DateTime createdAt;
  final String createdBy;
  final String createdById;
  final bool hasZonePreview;
  final String? originalFilePath;
  final String? detailFilePath;
  final double? cropLeft;
  final double? cropTop;
  final double? cropWidth;
  final double? cropHeight;

  const PhotoRecord({
    required this.id,
    required this.filePath,
    required this.componentId,
    required this.componentName,
    required this.description,
    required this.qualityStatus,
    required this.createdAt,
    required this.createdBy,
    required this.createdById,
    this.hasZonePreview = false,
    this.originalFilePath,
    this.detailFilePath,
    this.cropLeft,
    this.cropTop,
    this.cropWidth,
    this.cropHeight,
  });

  factory PhotoRecord.fromJson(Map<String, dynamic> json) {
    return PhotoRecord(
      id: json['id'] as String,
      filePath: json['filePath'] as String? ?? '',
      componentId: json['componentId'] as String? ?? '',
      componentName: json['componentName'] as String? ?? '',
      description: json['description'] as String? ?? '',
      qualityStatus: _normalizeQuality(json['qualityStatus'] as int?),
      createdAt: _toDateTime(json['createdAt']),
      createdBy: json['createdBy'] as String? ?? '',
      createdById: json['createdById'] as String? ?? '',
      hasZonePreview: json['hasZonePreview'] as bool? ?? false,
      originalFilePath: json['originalFilePath'] as String?,
      detailFilePath: json['detailFilePath'] as String?,
      cropLeft: (json['cropLeft'] as num?)?.toDouble(),
      cropTop: (json['cropTop'] as num?)?.toDouble(),
      cropWidth: (json['cropWidth'] as num?)?.toDouble(),
      cropHeight: (json['cropHeight'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'componentId': componentId,
      'componentName': componentName,
      'description': description,
      'qualityStatus': qualityStatus,
      'createdAt': createdAt.toIso8601String(),
      'createdBy': createdBy,
      'createdById': createdById,
      'hasZonePreview': hasZonePreview,
      if (originalFilePath != null) 'originalFilePath': originalFilePath,
      if (detailFilePath != null) 'detailFilePath': detailFilePath,
      if (cropLeft != null) 'cropLeft': cropLeft,
      if (cropTop != null) 'cropTop': cropTop,
      if (cropWidth != null) 'cropWidth': cropWidth,
      if (cropHeight != null) 'cropHeight': cropHeight,
    };
  }

  String get qualityLabel {
    switch (qualityStatus) {
      case 4:
        return 'Bonne';
      case 5:
        return 'Mauvaise';
      default:
        return 'Bonne';
    }
  }
}

int _normalizeQuality(int? value) {
  if (value == 5) return 5;
  return 4;
}

class Validators {
  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'Ce champ'} est requis';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'L\'email est requis';
    }
    final emailRegex = RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Format d\'email invalide';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est requis';
    }
    if (value.length < 6) {
      return 'Minimum 6 caractères';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Le numéro de téléphone est requis';
    }
    if (value.trim().length < 8) {
      return 'Numéro invalide';
    }
    return null;
  }
}

class _StorageKeys {
  static const String drafts = 'agc_new_drafts';
}

class _JsonStore {
  Future<List<Map<String, dynamic>>> readList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> writeList(String key, List<Map<String, dynamic>> values) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(values));
  }
}

class ManagedFileStorage {
  static Future<String> copyImage(
    String sourcePath, {
    required String folder,
    required String prefix,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw Exception('Image introuvable: $sourcePath');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(docsDir.path, 'agc_new', folder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final extension = p.extension(source.path).isEmpty ? '.jpg' : p.extension(source.path);
    final targetPath = p.join(
      targetDir.path,
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}$extension',
    );

    final copied = await source.copy(targetPath);
    return copied.path;
  }

  static Future<void> deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

class FirebaseAuthService {
  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<AppUser?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _loadOrCreateUserProfile(user);
  }

  Future<AppUser> signIn({
    required String login,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: login.trim(),
        password: password,
      );
      final profile = await _loadOrCreateUserProfile(credential.user!);
      await _requireVerifiedEmail(credential.user!);
      return profile;
    } on EmailNotVerifiedException {
      rethrow;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw Exception(_authErrorMessage(e));
    }
  }

  Future<AppUser> signUp({
    required String email,
    required String name,
    required String phone,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user!.updateDisplayName(name.trim());

      final user = AppUser(
        id: credential.user!.uid,
        email: email.trim(),
        name: name.trim(),
        phone: phone.trim(),
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(user.id).set({
        ...user.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await credential.user!.sendEmailVerification();

      return user;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw Exception(_authErrorMessage(e));
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Aucune session active');
    }
    await user.sendEmailVerification();
  }

  Future<bool> reloadEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<bool> isEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  AppUser? currentAppUser() {
    final user = _auth.currentUser;
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? '',
      phone: '',
      createdAt: DateTime.now(),
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> _requireVerifiedEmail(fb_auth.User user) async {
    await user.reload();
    final refreshed = _auth.currentUser;
    if (refreshed != null && !refreshed.emailVerified) {
      await refreshed.sendEmailVerification();
      throw EmailNotVerifiedException(refreshed.email ?? '');
    }
  }

  Future<AppUser> _loadOrCreateUserProfile(fb_auth.User firebaseUser) async {
    final docRef = _firestore.collection('users').doc(firebaseUser.uid);
    final snapshot = await docRef.get();

    if (snapshot.exists && snapshot.data() != null) {
      final data = snapshot.data()!;
      return AppUser.fromJson({
        'id': firebaseUser.uid,
        'email': data['email'] ?? firebaseUser.email ?? '',
        'name': data['name'] ?? firebaseUser.displayName ?? '',
        'phone': data['phone'] ?? '',
        'createdAt': data['createdAt'] ?? DateTime.now().toIso8601String(),
      });
    }

    final user = AppUser(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      name: firebaseUser.displayName ?? '',
      phone: '',
      createdAt: DateTime.now(),
    );

    await docRef.set({
      ...user.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return user;
  }
}

class FirestoreComponentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<ComponentItem>> listComponents() async {
    final snapshot = await _firestore.collection('components').get();
    final items = snapshot.docs
        .map((doc) => ComponentItem.fromJson({
              'id': doc.id,
              ...doc.data(),
            }))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<ComponentItem> createComponent({
    required String name,
    required String description,
    required String code,
    required String category,
    required String createdBy,
    required String createdById,
  }) async {
    final docRef = _firestore.collection('components').doc();
    final now = DateTime.now();
    final component = ComponentItem(
      id: docRef.id,
      name: name.trim(),
      description: description.trim(),
      code: code.trim(),
      category: category.trim(),
      createdBy: createdBy,
      createdById: createdById,
      createdAt: now,
      isActive: true,
    );

    await docRef.set({
      ...component.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return component;
  }
}

class LocalDraftService {
  final _store = _JsonStore();

  Future<List<DraftItem>> listDrafts() async {
    final values = await _store.readList(_StorageKeys.drafts);
    final items = values.map(DraftItem.fromJson).where((item) => item.isDraft).toList();
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  Future<DraftItem?> getDraft(String id) async {
    final drafts = await listDrafts();
    try {
      return drafts.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<DraftItem> saveDraft(DraftItem draft) async {
    final items = await listDrafts();
    final index = items.indexWhere((item) => item.id == draft.id);
    if (index == -1) {
      items.insert(0, draft);
    } else {
      items[index] = draft;
    }
    await _store.writeList(
      _StorageKeys.drafts,
      items.map((item) => item.toJson()).toList(),
    );
    return draft;
  }

  Future<void> deleteDraft(DraftItem draft) async {
    final items = await listDrafts();
    items.removeWhere((item) => item.id == draft.id);
    await _store.writeList(
      _StorageKeys.drafts,
      items.map((item) => item.toJson()).toList(),
    );
    try {
      await ManagedFileStorage.deleteIfExists(draft.filePath);
      if (draft.originalFilePath != null) {
        await ManagedFileStorage.deleteIfExists(draft.originalFilePath!);
      }
      if (draft.detailFilePath != null) {
        await ManagedFileStorage.deleteIfExists(draft.detailFilePath!);
      }
    } catch (_) {}
  }
}

class FirestorePhotoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;

  Future<List<PhotoRecord>> listPhotos() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return [];

    final snapshot = await _firestore
        .collection('photos')
        .where('createdById', isEqualTo: uid)
        .get();

    final items = snapshot.docs
        .map((doc) => PhotoRecord.fromJson({
              'id': doc.id,
              ...doc.data(),
            }))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<PhotoRecord> savePhoto(PhotoRecord photo) async {
    await _firestore.collection('photos').doc(photo.id).set({
      ...photo.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
      'localOnly': true,
    });
    return photo;
  }
}

class EmailNotVerifiedException implements Exception {
  final String email;

  const EmailNotVerifiedException(this.email);
}

class AuthProvider extends ChangeNotifier {
  final FirebaseAuthService _service = FirebaseAuthService();

  bool _isLoading = false;
  bool _isLoggedIn = false;
  bool _awaitingEmailVerification = false;
  String? _error;
  AppUser? _currentUser;

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  bool get awaitingEmailVerification => _awaitingEmailVerification;
  String? get error => _error;
  AppUser? get currentUser => _currentUser;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    try {
      _currentUser = await _service.restoreSession();
      if (_currentUser != null) {
        final verified = await _service.isEmailVerified();
        _isLoggedIn = verified;
        _awaitingEmailVerification = !verified;
      } else {
        _isLoggedIn = false;
        _awaitingEmailVerification = false;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String login,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _currentUser = await _service.signIn(login: login, password: password);
      _isLoggedIn = true;
      _awaitingEmailVerification = false;
      return true;
    } on EmailNotVerifiedException catch (e) {
      _currentUser = _service.currentAppUser();
      _isLoggedIn = false;
      _awaitingEmailVerification = true;
      _error = e.email.isEmpty ? null : e.email;
      return false;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isLoggedIn = false;
      _awaitingEmailVerification = false;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String email,
    required String name,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _currentUser = await _service.signUp(
        email: email,
        name: name,
        phone: phone,
        password: password,
      );
      _isLoggedIn = false;
      _awaitingEmailVerification = true;
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isLoggedIn = false;
      _awaitingEmailVerification = false;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _service.signOut();
      _currentUser = null;
      _isLoggedIn = false;
      _awaitingEmailVerification = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resendVerificationEmail() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.sendEmailVerification();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> checkEmailVerified() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final verified = await _service.reloadEmailVerified();
      if (verified) {
        _currentUser = await _service.restoreSession();
        _isLoggedIn = true;
        _awaitingEmailVerification = false;
      } else {
        _error = 'Email pas encore confirmé. Vérifiez votre boîte de réception.';
      }
      return verified;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class ComponentProvider extends ChangeNotifier {
  final FirestoreComponentService _service = FirestoreComponentService();

  bool _isLoading = false;
  List<ComponentItem> _components = [];
  String? _error;

  bool get isLoading => _isLoading;
  List<ComponentItem> get components => _components;
  String? get error => _error;

  Future<void> loadComponents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _components = await _service.listComponents();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createComponent({
    required String name,
    required String description,
    required String code,
    required String category,
    required String createdBy,
    required String createdById,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final item = await _service.createComponent(
        name: name,
        description: description,
        code: code,
        category: category,
        createdBy: createdBy,
        createdById: createdById,
      );
      _components.insert(0, item);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ComponentItem? byId(String id) {
    for (final item in _components) {
      if (item.id == id) return item;
    }
    return null;
  }
}

class DraftProvider extends ChangeNotifier {
  final LocalDraftService _service = LocalDraftService();

  bool _isLoading = false;
  List<DraftItem> _drafts = [];
  String? _error;

  bool get isLoading => _isLoading;
  List<DraftItem> get drafts => _drafts;
  String? get error => _error;

  Future<void> loadDrafts() async {
    _isLoading = true;
    notifyListeners();
    try {
      _drafts = await _service.listDrafts();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<DraftItem?> getDraftById(String id) async {
    return _service.getDraft(id);
  }

  Future<void> saveDraft(DraftItem draft) async {
    final saved = await _service.saveDraft(draft);
    final index = _drafts.indexWhere((item) => item.id == saved.id);
    if (index == -1) {
      _drafts.insert(0, saved);
    } else {
      _drafts[index] = saved;
    }
    _drafts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }

  Future<void> deleteDraft(DraftItem draft) async {
    await _service.deleteDraft(draft);
    _drafts.removeWhere((item) => item.id == draft.id);
    notifyListeners();
  }
}

class PhotoProvider extends ChangeNotifier {
  final FirestorePhotoService _service = FirestorePhotoService();

  bool _isLoading = false;
  List<PhotoRecord> _photos = [];
  String? _error;

  bool get isLoading => _isLoading;
  List<PhotoRecord> get photos => _photos;
  String? get error => _error;

  Future<void> loadPhotos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _photos = await _service.listPhotos();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addPhoto(PhotoRecord photo) async {
    final saved = await _service.savePhoto(photo);
    _photos.insert(0, saved);
    notifyListeners();
  }
}

DateTime _toDateTime(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

String _authErrorMessage(fb_auth.FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return 'Email invalide';
    case 'user-not-found':
      return 'Utilisateur introuvable';
    case 'wrong-password':
    case 'invalid-credential':
      return 'Email ou mot de passe incorrect';
    case 'email-already-in-use':
      return 'Cet email existe déjà';
    case 'weak-password':
      return 'Mot de passe trop faible';
    case 'network-request-failed':
      return 'Problème réseau';
    default:
      return e.message ?? 'Erreur Firebase';
  }
}
