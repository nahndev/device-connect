#ifndef WINDOWS_CORE_PRINTER_H
#define WINDOWS_CORE_PRINTER_H

#include <stdint.h>

// native/WindowsCore/Printer

// Printers installed in Windows, as a JSON array.
char *wc_list_printers(void);

// Prints a PDF silently. Returns 0 on success, otherwise an error code.
int32_t wc_print_pdf(const char *printer_name, const char *pdf_path);

// Prints a sample test page to printer_name using GDI. Returns 0 on success, otherwise an error code.
int32_t wc_print_test_page(const char *printer_name);

#endif
