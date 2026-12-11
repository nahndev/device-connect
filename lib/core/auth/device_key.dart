/// The device's signing key (spec §4.1): created on the device, the private key never leaves it.
abstract interface class DeviceKey {
  /// Creates the key if missing.
  Future<void> ensure();

  /// Public key as a JWK (`{kty: EC, crv: P-256, x, y}`), sent when pairing.
  Future<Map<String, Object?>> publicJwk();

  /// ES256 signature of [data] as base64url of r||s.
  Future<String> sign(String data);

  Future<void> delete();
}
