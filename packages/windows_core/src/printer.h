#ifndef WINDOWS_CORE_PRINTER_H
#define WINDOWS_CORE_PRINTER_H

#include <stdint.h>

// native/WindowsCore/Printer
// Printing and waiting block: call them off the UI thread.

// Printers installed in Windows as a JSON array of {"id","name","status","isDefault"}, released with wc_free.
// id: SHA-256 (hex) of driver name and port, stable across renames. status: ready | busy | offline | error.
// Returns 0 on success, otherwise an error code.
int32_t wc_list_printers(char **out_json);

// Waits up to timeout_ms for a printer to be added, removed, renamed or to change state.
// *out_changed is 1 on a change, 0 on timeout. Changes between calls are not lost.
// Returns 0 on success, otherwise an error code.
int32_t wc_wait_printer_change(int32_t timeout_ms, int32_t *out_changed);

// Prints a PDF silently with the printer's default settings, each page fitted to the printable area.
// Returns 0 on success, otherwise an error code.
int32_t wc_print_pdf(const char *printer_name, const char *pdf_path);

#endif
