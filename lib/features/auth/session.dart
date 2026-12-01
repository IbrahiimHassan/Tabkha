import '../../core/models/models.dart';

enum SessionStatus { unknown, signedOut, signedIn }

/// Everything the router guard needs to know about the current user.
class SessionState {
  final SessionStatus status;
  final AppUser? user;
  final Vendor? vendor; // cooks only; null until the kitchen is created

  const SessionState._(this.status, this.user, this.vendor);
  const SessionState.unknown() : this._(SessionStatus.unknown, null, null);
  const SessionState.signedOut() : this._(SessionStatus.signedOut, null, null);
  const SessionState.signedIn(AppUser user, {Vendor? vendor}) : this._(SessionStatus.signedIn, user, vendor);

  bool get isSignedIn => status == SessionStatus.signedIn;
}
