/// Explicit result and failure types replacing raw exceptions across layers.
sealed class AppFailure {
  const AppFailure({required this.message, this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure({required super.message, super.code, super.cause});
}

final class McpFailure extends AppFailure {
  const McpFailure({
    required super.message,
    super.code,
    super.cause,
    this.toolName,
    this.isRetryable = false,
  });

  final String? toolName;
  final bool isRetryable;
}

final class StorageFailure extends AppFailure {
  const StorageFailure({required super.message, super.code, super.cause});
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure({required super.message, super.code, super.cause});
}

final class InsufficientCreditsFailure extends AppFailure {
  const InsufficientCreditsFailure({
    required super.message,
    required this.requiredHalfUnits,
    required this.availableHalfUnits,
    this.canAffordStandard = false,
  }) : super(code: 'insufficient_credits');

  final int requiredHalfUnits;
  final int availableHalfUnits;
  final bool canAffordStandard;
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({required super.message, super.code, super.cause});
}

sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isError => this is Err<T>;

  T? get dataOrNull => switch (this) {
    Success<T>(:final data) => data,
    Err<T>() => null,
  };

  AppFailure? get failureOrNull => switch (this) {
    Success<T>() => null,
    Err<T>(:final failure) => failure,
  };

  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(AppFailure failure) onFailure,
  }) => switch (this) {
    Success<T>(:final data) => onSuccess(data),
    Err<T>(:final failure) => onFailure(failure),
  };

  Result<R> map<R>(R Function(T data) transform) => switch (this) {
    Success<T>(:final data) => Success(transform(data)),
    Err<T>(:final failure) => Err(failure),
  };
}

final class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AppFailure failure;
}
