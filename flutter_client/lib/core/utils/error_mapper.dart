/// Maps raw internal/network/server exceptions into clear, safe user-facing messages.
/// Never expose infrastructure names (Cloudflare, R2, Supabase, Postgres) or stack traces to end users.
class ErrorMapper {
  static String mapMediaError(Object error) {
    final msg = error.toString().toUpperCase();

    if (msg.contains('FILE_TOO_LARGE') || msg.contains('413')) {
      return 'Photo is too large. Please select an image under 2 MB.';
    }
    if (msg.contains('INVALID_MIME_TYPE')) {
      return 'Unsupported image format. Please use a JPG, PNG, or WebP photo.';
    }
    if (msg.contains('RATE_LIMITED') || msg.contains('429')) {
      return 'Too many uploads right now. Please wait a few minutes and try again.';
    }
    if (msg.contains('NOT_AUTHENTICATED') || msg.contains('UNAUTHORIZED') || msg.contains('401')) {
      return 'Your session has expired. Please sign in again to upload photos.';
    }
    if (msg.contains('FORBIDDEN') || msg.contains('403')) {
      return 'You do not have permission to perform this photo action.';
    }
    if (msg.contains('R2_NOT_CONFIGURED') || msg.contains('503')) {
      return 'Image upload service is not enabled yet. You can paste a photo link below for now.';
    }
    if (_isNetworkError(msg)) {
      return 'Uploading failed. Please check your internet connection and tap Retry.';
    }
    if (msg.contains('500') || msg.contains('502') || msg.contains('504')) {
      return 'Upload server is temporarily busy. Please tap Retry in a moment.';
    }
    return 'Could not upload the photo right now. Your photo is saved — please tap Retry.';
  }

  static String mapInventoryError(Object error) {
    final msg = error.toString().toUpperCase();

    if (msg.contains('23505') || msg.contains('DUPLICATE KEY')) {
      return 'A product with this SKU code already exists. Please use a unique SKU.';
    }
    if (msg.contains('ACCESS DENIED') || msg.contains('42501') || msg.contains('FORBIDDEN')) {
      return 'Your account role does not allow changing this field or deleting items.';
    }
    if (_isNetworkError(msg)) {
      return 'Unable to save changes. Please check your internet connection and try again.';
    }
    return 'Could not save product changes. Please review the fields and try again.';
  }

  static String mapAuthError(Object error) {
    final msg = error.toString().toUpperCase();

    if (msg.contains('INVALID LOGIN CREDENTIALS') || msg.contains('INVALID_CREDENTIALS')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (msg.contains('EMAIL NOT CONFIRMED')) {
      return 'Please verify your email address before signing in.';
    }
    if (msg.contains('429') || msg.contains('TOO MANY REQUESTS')) {
      return 'Too many login attempts. Please wait a moment and try again.';
    }
    if (_isNetworkError(msg)) {
      return 'Cannot sign in right now. Please check your internet connection.';
    }
    return 'Sign in failed. Please check your details and try again.';
  }

  static String mapDispatchError(Object error) {
    final msg = error.toString().toUpperCase();

    if (msg.contains('INVALID OTP') || msg.contains('WRONG')) {
      return 'Incorrect 6-digit code. Please confirm the code with the driver.';
    }
    if (msg.contains('EXPIRED')) {
      return 'This code has expired. Tap Resend OTP to send a fresh code to the driver.';
    }
    if (msg.contains('MUST BE DISPATCHED')) {
      return 'This order must be marked Dispatched before sending an arrival code.';
    }
    if (_isNetworkError(msg)) {
      return 'Network error. Please check your internet connection and try again.';
    }
    return 'Could not process delivery update. Please try again.';
  }

  static String mapOrderError(Object error) {
    final msg = error.toString().toUpperCase();

    if (msg.contains('42501') || msg.contains('FORBIDDEN') || msg.contains('RLS')) {
      return 'You do not have permission to perform this order action.';
    }
    if (msg.contains('401') || msg.contains('UNAUTHORIZED')) {
      return 'Session expired. Please sign in again to manage orders.';
    }
    if (_isNetworkError(msg)) {
      return 'Connection lost. Please check your internet connection and try again.';
    }
    return 'Could not update order right now. Please try again.';
  }

  static bool _isNetworkError(String upperMsg) {
    return upperMsg.contains('SOCKETEXCEPTION') ||
        upperMsg.contains('CLIENTEXCEPTION') ||
        upperMsg.contains('TIMEOUTEXCEPTION') ||
        upperMsg.contains('FAILED HOST LOOKUP') ||
        upperMsg.contains('NETWORK') ||
        upperMsg.contains('CONNECTION') ||
        upperMsg.contains('XMLHTTPREQUEST') ||
        upperMsg.contains('FAILED TO FETCH');
  }
}
