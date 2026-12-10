#ifndef LEANEO_WINDOWS_H
#define LEANEO_WINDOWS_H

#include <stdint.h>

// C ABI exported by the .NET Native AOT library (native/LeaneoWindows).
// Strings are UTF-8. Strings returned by the library must be released with lw_free.

// Library version, e.g. "0.1.0".
char *lw_version(void);

// Printers installed in Windows, as a JSON array.
char *lw_list_printers(void);

// Prints a PDF silently. Returns 0 on success, otherwise an error code.
int32_t lw_print_pdf(const char *printer_name, const char *pdf_path);

void lw_free(void *ptr);

#endif
