using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using WindowsCore.Common;

namespace WindowsCore.Printer;

// Printers installed in Windows (local and connections), with a stable id and a simple status.
public static unsafe class PrinterDiscovery
{
    private const uint StatusPaused = 0x1;
    private const uint StatusError = 0x2;
    private const uint StatusPaperJam = 0x8;
    private const uint StatusPaperOut = 0x10;
    private const uint StatusPaperProblem = 0x40;
    private const uint StatusOffline = 0x80;
    private const uint StatusIoActive = 0x100;
    private const uint StatusBusy = 0x200;
    private const uint StatusPrinting = 0x400;
    private const uint StatusOutputBinFull = 0x800;
    private const uint StatusNotAvailable = 0x1000;
    private const uint StatusWaiting = 0x2000;
    private const uint StatusProcessing = 0x4000;
    private const uint StatusInitializing = 0x8000;
    private const uint StatusWarmingUp = 0x10000;
    private const uint StatusNoToner = 0x40000;
    private const uint StatusUserIntervention = 0x100000;
    private const uint StatusOutOfMemory = 0x200000;
    private const uint StatusDoorOpen = 0x400000;
    private const uint StatusServerUnknown = 0x800000;
    private const uint AttributeWorkOffline = 0x400;

    private const uint OfflineStatuses = StatusOffline | StatusNotAvailable | StatusServerUnknown;
    private const uint ErrorStatuses = StatusPaused | StatusError | StatusPaperJam | StatusPaperOut | StatusPaperProblem
        | StatusOutputBinFull | StatusNoToner | StatusUserIntervention | StatusOutOfMemory | StatusDoorOpen;
    private const uint BusyStatuses = StatusIoActive | StatusBusy | StatusPrinting | StatusWaiting | StatusProcessing
        | StatusInitializing | StatusWarmingUp;

    public static string ListJson() => JsonSerializer.Serialize(List(), PrinterJsonContext.Default.ListPrinterInfo);

    public static List<PrinterInfo> List()
    {
        const uint flags = Winspool.PrinterEnumLocal | Winspool.PrinterEnumConnections;
        uint needed = 0, returned = 0;
        if (!Winspool.EnumPrinters(flags, null, 2, null, 0, &needed, &returned)
            && Marshal.GetLastPInvokeError() != Winspool.ErrorInsufficientBuffer)
            throw new NativeException(NativeErrors.SpoolerFailed, "EnumPrinters failed");
        if (needed == 0) return [];

        var buffer = new byte[needed];
        fixed (byte* data = buffer)
        {
            if (!Winspool.EnumPrinters(flags, null, 2, data, needed, &needed, &returned))
                throw new NativeException(NativeErrors.SpoolerFailed, "EnumPrinters failed");
            var defaultName = DefaultPrinterName();
            var infos = (Winspool.PrinterInfo2*)data;
            var printers = new List<PrinterInfo>((int)returned);
            for (var i = 0; i < returned; i++)
            {
                var info = infos[i];
                var name = new string(info.PrinterName);
                printers.Add(new PrinterInfo(
                    Id(info),
                    name,
                    Status(info.Status, info.Attributes),
                    string.Equals(name, defaultName, StringComparison.OrdinalIgnoreCase)));
            }
            return printers;
        }
    }

    // Bound to the device (driver + port), never to the name: renaming keeps the id.
    private static string Id(Winspool.PrinterInfo2 info)
    {
        var key = $"{Read(info.DriverName)}\n{Read(info.PortName)}";
        return Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(key)));
    }

    private static string Status(uint status, uint attributes)
    {
        if ((status & OfflineStatuses) != 0 || (attributes & AttributeWorkOffline) != 0) return "offline";
        if ((status & ErrorStatuses) != 0) return "error";
        if ((status & BusyStatuses) != 0) return "busy";
        return "ready";
    }

    private static string? DefaultPrinterName()
    {
        uint size = 0;
        Winspool.GetDefaultPrinter(null, &size);
        if (size == 0) return null;
        var buffer = new char[size];
        fixed (char* name = buffer)
        {
            return Winspool.GetDefaultPrinter(name, &size) ? new string(name) : null;
        }
    }

    private static string Read(char* text) => text == null ? "" : new string(text);
}
