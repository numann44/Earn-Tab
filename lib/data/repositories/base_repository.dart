import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';

/// Tüm repository'ler için base sınıf
abstract class BaseRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  BaseRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Firestore instance
  FirebaseFirestore get firestore => _firestore;

  /// Auth instance
  FirebaseAuth get auth => _auth;

  /// Aktif kullanıcı ID'si
  String? get userId => _auth.currentUser?.uid;

  /// Kullanıcı giriş yapmış mı
  bool get isAuthenticated => userId != null;

  /// Kullanıcı collection referansı
  DocumentReference get userDocument {
    if (userId == null) {
      throw Exception('User not authenticated');
    }
    return _firestore.collection(AppStrings.usersCollection).doc(userId);
  }

  /// Alt collection referansı oluştur
  CollectionReference getSubCollection(String collectionName) {
    return userDocument.collection(collectionName);
  }

  /// Güvenli async işlem wrapper'ı
  Future<Result<T>> safeCall<T>(Future<T> Function() call) async {
    try {
      final result = await call();
      return Success(result);
    } on FirebaseException catch (e) {
      return Failure('Firebase error: ${e.message}', e);
    } on Exception catch (e) {
      return Failure('Error: ${e.toString()}', e);
    } catch (e) {
      return Failure('Unknown error: $e');
    }
  }
}
