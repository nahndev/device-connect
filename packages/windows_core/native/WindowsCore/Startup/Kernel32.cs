using System.Runtime.InteropServices;

namespace WindowsCore.Startup;

// Package identity (kernel32.dll), source-generated P/Invoke.
internal static unsafe partial class Kernel32
{
    private const int AppModelErrorNoPackage = 15700;

    [LibraryImport("kernel32.dll")]
    private static partial int GetCurrentPackageFullName(uint* length, char* fullName);

    public static bool HasPackageIdentity()
    {
        uint length = 0;
        return GetCurrentPackageFullName(&length, null) != AppModelErrorNoPackage;
    }
}
