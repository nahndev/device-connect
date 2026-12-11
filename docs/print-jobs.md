# Print jobs

`lib/features/print_jobs`: receives jobs, prints silently, reports the result (spec A5, §4.2, B6).

## Flow

1. Mercure `job.created` carries the job id.
2. Fetch `PrintJobsService.jobDetail`: printer, signed PDF link, SHA-256.
3. Download to a temp file, check SHA-256, print with `wc_print_pdf`, delete the file.
4. Report with `PrintJobsService.reportStatus`: *Printed* or failed with a cause.
5. On reconnect, fetch every pending job.

Server statuses: Pending → Printing → Printed / Failed (3 tries: now, +30 s, +2 min) / Cancelled. *Printed* = accepted by the spooler.

The main window shows the 20 most recent jobs.

## Current state

- `PrintJobsRepositoryImpl`: queue fed by `job.created` and by `PrintJobsService.pendingJobIds` after each (re)connection; one job at a time; an id waiting or printing is queued once (a job Leaneo sends again after it finished is printed again).
- Per job: detail → report `printing` → printer exists (`PrintersRepository.current`, not `notFound`) and is enabled → download into a temp folder → SHA-256 → print → delete the folder (`finally`) → report `printed` or `failed` with `errorCode`.
- 409 on a status report = cancelled in Leaneo (`ErrorCode.jobCancelled`): stops, shown as *Đã huỷ*, `failed` not reported. A failed detail request is not reported; the job comes back as pending after the next reconnection.
- `PdfDownloader`: own Dio (signed link, maybe another host, no Bearer), SHA-256 with `crypto` → `downloadFailed` / `checksumMismatch`.
- Printing through `PdfPrinter` (`lib/core/printing/`), shared with the printers' test page: `WindowsCoreException` → `printerNotFound` / `printFailed`.
- Each finished job adds a `PrinterLogKind.job` entry to the printer's log; `PrintJobsBloc` shows the `maxRecentJobs` latest.
- Retries (now, +30 s, +2 min) are Leaneo's: it sends `job.created` again. Its answer to `failed` gives
  `nextAttemptAt` (null after the last attempt), kept on `PrintJob` with `attempt` / `maxAttempts` from the detail.
- Scheduled retry in the UI: badge **Chờ in lại**, "In lại lúc HH:mm:ss (lần n/m)" and **Huỷ in lại**
  (`PrintJobRetryCancelled` → `PrintJobsRepository.cancelRetry` → `POST /jobs/{id}/cancel`). The job then shows
  *Đã huỷ*; 409 (`ErrorCode.jobNotCancellable`) = the retry already started, shown in a SnackBar.
- Mock dashboard: create a job for a printer, cancel it, see attempts and error codes.
- To check on Windows: real printing (`wc_print_pdf`) end to end.
