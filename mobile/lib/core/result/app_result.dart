sealed class AppResult<T> {
  const AppResult();
}

final class AppSuccess<T> extends AppResult<T> {
  const AppSuccess(this.value);
  final T value;
}

final class AppError<T> extends AppResult<T> {
  const AppError(this.message, {this.isNetworkError = false, this.statusCode});
  final String message;
  final bool isNetworkError;
  final int? statusCode;
}
