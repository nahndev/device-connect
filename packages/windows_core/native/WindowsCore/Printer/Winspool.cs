using System.Runtime.InteropServices;

namespace WindowsCore.Printer;

// Print spooler (winspool.drv), source-generated P/Invoke.
internal static unsafe partial class Winspool
{
    public const uint PrinterEnumLocal = 0x2;
    public const uint PrinterEnumConnections = 0x4;
    public const uint PrinterChangePrinter = 0xFF;
    public const int ErrorInsufficientBuffer = 122;

    [StructLayout(LayoutKind.Sequential)]
    public struct PrinterInfo2
    {
        public char* ServerName;
        public char* PrinterName;
        public char* ShareName;
        public char* PortName;
        public char* DriverName;
        public char* Comment;
        public char* Location;
        public IntPtr DevMode;
        public char* SepFile;
        public char* PrintProcessor;
        public char* Datatype;
        public char* Parameters;
        public IntPtr SecurityDescriptor;
        public uint Attributes;
        public uint Priority;
        public uint DefaultPriority;
        public uint StartTime;
        public uint UntilTime;
        public uint Status;
        public uint Jobs;
        public uint AveragePpm;
    }

    [LibraryImport("winspool.drv", EntryPoint = "EnumPrintersW", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool EnumPrinters(uint flags, char* name, uint level, byte* buffer, uint bufferSize, uint* needed, uint* returned);

    [LibraryImport("winspool.drv", EntryPoint = "GetDefaultPrinterW", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetDefaultPrinter(char* buffer, uint* size);

    [LibraryImport("winspool.drv", EntryPoint = "OpenPrinterW", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool OpenPrinter(char* name, IntPtr* printer, IntPtr defaults);

    [LibraryImport("winspool.drv", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool ClosePrinter(IntPtr printer);

    [LibraryImport("winspool.drv", SetLastError = true)]
    public static partial IntPtr FindFirstPrinterChangeNotification(IntPtr printer, uint filter, uint options, IntPtr notifyOptions);

    [LibraryImport("winspool.drv", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool FindNextPrinterChangeNotification(IntPtr change, uint* changeKind, IntPtr options, IntPtr info);

    [LibraryImport("kernel32.dll", SetLastError = true)]
    public static partial uint WaitForSingleObject(IntPtr handle, uint milliseconds);
}
