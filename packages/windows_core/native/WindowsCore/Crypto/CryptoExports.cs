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
        var code = Run(keyName, name => isHardware = DeviceKey.Ensure(name));
        *outIsHardware = isHardware ? 1 : 0;
        return code;
    }

    [UnmanagedCallersOnly(EntryPoint = "wc_key_public_jwk")]
    public static int PublicJwk(IntPtr keyName, IntPtr* outJwk) => RunString(keyName, outJwk, DeviceKey.PublicJwk);

    [UnmanagedCallersOnly(EntryPoint = "wc_key_sign")]
    public static int Sign(IntPtr keyName, IntPtr data, IntPtr* outSignature)
    {
        var text = Marshal.PtrToStringUTF8(data);
        if (text is null) return NativeErrors.InvalidArgument;
        return RunString(keyName, outSignature, name => DeviceKey.Sign(name, text));
    }

    [UnmanagedCallersOnly(EntryPoint = "wc_key_delete")]
    public static int Delete(IntPtr keyName) => Run(keyName, DeviceKey.Delete);

    private static int RunString(IntPtr keyName, IntPtr* output, Func<string, string> call)
    {
        if (output == null) return NativeErrors.InvalidArgument;
        *output = IntPtr.Zero;
        var result = IntPtr.Zero;
        var code = Run(keyName, name => result = Marshal.StringToCoTaskMemUTF8(call(name)));
        *output = result;
        return code;
    }

    private static int Run(IntPtr keyName, Action<string> call)
    {
        try
        {
            var name = Marshal.PtrToStringUTF8(keyName);
            if (string.IsNullOrEmpty(name)) return NativeErrors.InvalidArgument;
            call(name);
            return NativeErrors.Success;
        }
        catch (DeviceKeyNotFoundException)
        {
            return NativeErrors.KeyNotFound;
        }
        catch
        {
            return NativeErrors.KeyFailed;
        }
    }
}
