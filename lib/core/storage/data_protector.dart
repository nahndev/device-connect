/// Encrypts local data for the current Windows user (DPAPI, spec §4.1).
abstract interface class DataProtector {
  Future<String> protect(String plainText);

  Future<String> unprotect(String protectedText);
}
