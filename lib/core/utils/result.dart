/// İşlem sonucu için sealed class
///
/// Kullanım örneği:
/// ```dart
/// final result = await repository.getItems();
/// switch (result) {
///   case Success(data: final items):
///     debugPrint('Items: $items');
///   case Failure(message: final msg):
///     debugPrint('Error: $msg');
/// }
/// ```
sealed class Result<T> {
  const Result();

  /// Başarılı mı kontrolü
  bool get isSuccess => this is Success<T>;

  /// Başarısız mı kontrolü
  bool get isFailure => this is Failure<T>;

  /// Başarılı ise veriyi al, değilse null
  T? get dataOrNull => isSuccess ? (this as Success<T>).data : null;

  /// Başarılı ise veriyi al, değilse varsayılan değer
  T dataOr(T defaultValue) =>
      isSuccess ? (this as Success<T>).data : defaultValue;

  /// Hata mesajını al
  String? get errorMessage => isFailure ? (this as Failure<T>).message : null;

  /// Sonucu map'le
  Result<R> map<R>(R Function(T data) transform) {
    return switch (this) {
      Success(data: final data) => Success(transform(data)),
      Failure(message: final msg, exception: final ex) => Failure(msg, ex),
    };
  }

  /// Sonucu fold et (her iki durumu da handle et)
  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(String message, Exception? exception) onFailure,
  }) {
    return switch (this) {
      Success(data: final data) => onSuccess(data),
      Failure(message: final msg, exception: final ex) => onFailure(msg, ex),
    };
  }

  /// Başarılı ise callback çalıştır
  Result<T> onSuccess(void Function(T data) callback) {
    if (this is Success<T>) {
      callback((this as Success<T>).data);
    }
    return this;
  }

  /// Başarısız ise callback çalıştır
  Result<T> onFailure(
    void Function(String message, Exception? exception) callback,
  ) {
    if (this is Failure<T>) {
      final failure = this as Failure<T>;
      callback(failure.message, failure.exception);
    }
    return this;
  }
}

/// Başarılı sonuç
final class Success<T> extends Result<T> {
  final T data;

  const Success(this.data);

  @override
  String toString() => 'Success($data)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Success<T> &&
          runtimeType == other.runtimeType &&
          data == other.data;

  @override
  int get hashCode => data.hashCode;
}

/// Başarısız sonuç
final class Failure<T> extends Result<T> {
  final String message;
  final Exception? exception;

  const Failure(this.message, [this.exception]);

  @override
  String toString() => 'Failure($message)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failure<T> &&
          runtimeType == other.runtimeType &&
          message == other.message;

  @override
  int get hashCode => message.hashCode;
}

/// Result oluşturmak için helper extension
extension ResultExtension<T> on T {
  /// Değeri Success olarak wrap et
  Result<T> toSuccess() => Success(this);
}

/// Future için Result extension
extension FutureResultExtension<T> on Future<T> {
  /// Future'ı Result'a çevir
  Future<Result<T>> toResult({String? errorMessage}) async {
    try {
      final data = await this;
      return Success(data);
    } on Exception catch (e) {
      return Failure(errorMessage ?? e.toString(), e);
    } catch (e) {
      return Failure(errorMessage ?? e.toString());
    }
  }
}
