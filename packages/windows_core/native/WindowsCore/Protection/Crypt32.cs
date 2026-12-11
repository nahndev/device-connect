using System.Runtime.InteropServices;

namespace WindowsCore.Protection;

// DPAPI (crypt32.dll), source-generated P/Invoke.
internal static unsafe partial class Crypt32
{
    public const int CryptProtectUiForbidden = 0x1;

    [StructLayout(LayoutKind.Sequential)]
    public struct DataBlob
    {
        public int Size;
        public byte* Data;
    }

    [LibraryImport("crypt32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool CryptProtectData(
        DataBlob* dataIn,
        IntPtr description,
        DataBlob* optionalEntropy,
        IntPtr reserved,
        IntPtr promptStruct,
        int flags,
        DataBlob* dataOut);

    [LibraryImport("crypt32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool CryptUnprotectData(
        DataBlob* dataIn,
        IntPtr description,
        DataBlob* optionalEntropy,
        IntPtr reserved,
        IntPtr promptStruct,
        int flags,
        DataBlob* dataOut);

    [LibraryImport("kernel32.dll")]
    public static partial IntPtr LocalFree(IntPtr memory);
}
