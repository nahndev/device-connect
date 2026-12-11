using System.Runtime.InteropServices;
using WindowsCore.Common;

namespace WindowsCore.Protection;

// C ABI declared in src/protection.h. Keep both in sync.
public static unsafe class ProtectionExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_protect")]
    public static int Protect(IntPtr plainText, IntPtr* outProtected) => NativeCall.ReturnString(
        outProtected,
        () => DataProtection.Protect(NativeCall.Text(plainText, isEmptyAllowed: true)),
        NativeErrors.ProtectionFailed);

    [UnmanagedCallersOnly(EntryPoint = "wc_unprotect")]
    public static int Unprotect(IntPtr protectedBase64, IntPtr* outPlainText) => NativeCall.ReturnString(
        outPlainText,
        () => DataProtection.Unprotect(NativeCall.Text(protectedBase64, isEmptyAllowed: true)),
        NativeErrors.ProtectionFailed);
}
