using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Crypto;

// C ABI declared in src/crypto.h. Keep both in sync.
public static unsafe class CryptoExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_key_ensure")]
    public static int Ensure(IntPtr keyName, int* outIsHardware)
    {
        if (outIsHardware == null) return NativeErrors.InvalidArgument;
        var isHardware = false;
        var code = NativeCall.Run(() => isHardware = DeviceKey.Ensure(NativeCall.Text(keyName)), NativeErrors.KeyFailed);
        *outIsHardware = isHardware ? 1 : 0;
        return code;
    }

    [UnmanagedCallersOnly(EntryPoint = "wc_key_public_jwk")]
    public static int PublicJwk(IntPtr keyName, IntPtr* outJwk) =>
        NativeCall.ReturnString(outJwk, () => DeviceKey.PublicJwk(NativeCall.Text(keyName)), NativeErrors.KeyFailed);

    [UnmanagedCallersOnly(EntryPoint = "wc_key_sign")]
    public static int Sign(IntPtr keyName, IntPtr data, IntPtr* outSignature) => NativeCall.ReturnString(
        outSignature,
        () => DeviceKey.Sign(NativeCall.Text(keyName), NativeCall.Text(data, isEmptyAllowed: true)),
        NativeErrors.KeyFailed);

    [UnmanagedCallersOnly(EntryPoint = "wc_key_delete")]
    public static int Delete(IntPtr keyName) =>
        NativeCall.Run(() => DeviceKey.Delete(NativeCall.Text(keyName)), NativeErrors.KeyFailed);
}
