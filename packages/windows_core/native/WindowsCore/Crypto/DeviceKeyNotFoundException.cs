namespace WindowsCore.Crypto;

// The device key does not exist in any provider.
public sealed class DeviceKeyNotFoundException(string keyName) : Exception($"Device key not found: {keyName}");
