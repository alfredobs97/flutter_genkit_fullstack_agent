import 'dart:io';
import 'dart:typed_data';

/// Whether [address] belongs to the public internet.
///
/// Blocks loopback, private, link-local (which includes the cloud metadata
/// service at 169.254.169.254), multicast and reserved ranges.
bool isPublicAddress(InternetAddress address) {
  final bytes = address.rawAddress;
  return switch (bytes.length) {
    4 => _isPublicV4(bytes),
    16 => _isPublicV6(bytes),
    _ => false,
  };
}

bool _isPublicV4(Uint8List bytes) => switch (bytes) {
  [0 || 10 || 127, ...] => false,
  [100, >= 64 && < 128, ...] => false,
  [169, 254, ...] => false,
  [172, >= 16 && < 32, ...] => false,
  [192, 168, ...] => false,
  [192, 0, 0 || 2, _] => false,
  [192, 88, 99, _] => false,
  [198, 18 || 19, ...] => false,
  [198, 51, 100, _] => false,
  [203, 0, 113, _] => false,
  [>= 224, ...] => false,
  _ => true,
};

bool _isPublicV6(Uint8List bytes) {
  // IPv4 addresses written as IPv6 (::ffff:10.0.0.1) and NAT64 (64:ff9b::/96).
  final isMapped =
      bytes.take(10).every((b) => b == 0) &&
      bytes[10] == 255 &&
      bytes[11] == 255;
  final isNat64 =
      bytes[0] == 0 &&
      bytes[1] == 0x64 &&
      bytes[2] == 0xff &&
      bytes[3] == 0x9b &&
      bytes.getRange(4, 12).every((b) => b == 0);
  if (isMapped || isNat64) return _isPublicV4(bytes.sublist(12));

  return switch (bytes) {
    // Teredo and other special uses, documentation, and 6to4.
    [0x20, 0x01, 0 || 1, ...] => false,
    [0x20, 0x01, 0x0d, 0xb8, ...] => false,
    [0x20, 0x02, ...] => false,
    // Only 2000::/3 is assigned for the public internet.
    [>= 0x20 && < 0x40, ...] => true,
    _ => false,
  };
}
