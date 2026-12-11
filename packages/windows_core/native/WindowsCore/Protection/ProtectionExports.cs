using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Protection;

// C ABI declared in src/protection.h. Keep both in sync.
public static unsafe class ProtectionExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_protect")]
    public static int Protect(IntPtr plainText, IntPtr* outProtected) =>
        Run(plainText, outProtected, DataProtection.Protect);

    [UnmanagedCallersOnly(EntryPoint = "wc_unprotect")]
    public static int Unprotect(IntPtr protectedBase64, IntPtr* outPlainText) =>
        Run(protectedBase64, outPlainText, DataProtection.Unprotect);

    private static int Run(IntPtr input, IntPtr* output, Func<string, string> transform)
    {
        if (output == null) return NativeErrors.InvalidArgument;
        *output = IntPtr.Zero;
        try
        {
            var text = Marshal.PtrToStringUTF8(input);
            if (text is null) return NativeErrors.InvalidArgument;
            *output = Marshal.StringToCoTaskMemUTF8(transform(text));
            return NativeErrors.Success;
        }
        catch (FormatException)
        {
            return NativeErrors.InvalidArgument;
        }
        catch
        {
            return NativeErrors.ProtectionFailed;
        }
    }
}
