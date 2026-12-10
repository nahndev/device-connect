using System.Runtime.InteropServices;

namespace WindowsCore.Common;

// C ABI declared in src/common.h. Keep both in sync.
public static class CommonExports
{
    [UnmanagedCallersOnly(EntryPoint = "wc_version")]
    public static IntPtr Version() => Marshal.StringToCoTaskMemUTF8("0.1.0");

    [UnmanagedCallersOnly(EntryPoint = "wc_free")]
    public static void Free(IntPtr ptr) => Marshal.FreeCoTaskMem(ptr);
}
