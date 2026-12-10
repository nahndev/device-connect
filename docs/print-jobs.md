# Print jobs

`lib/features/print_jobs`: receives jobs, prints silently, reports the result (spec A5, §4.2, B6).

## Flow

1. Mercure `MERCURE_EVENT_NEW_JOB` carries the job id.
2. Fetch `ENDPOINT_JOB_DETAIL` (`{jobId}`): printer, signed PDF link, SHA-256.
3. Download to a temp file, check SHA-256, print with `wc_print_pdf`, delete the file.
4. Report to `ENDPOINT_JOB_STATUS`: *Printed* or failed with a cause.
5. On reconnect, fetch every pending job.

Server statuses: Pending → Printing → Printed / Failed (3 tries: now, +30 s, +2 min) / Cancelled. *Printed* = accepted by the spooler.

The main window shows the 20 most recent jobs.

## Current state

- Done: `wc_print_pdf` stub (`-1`).
- Done: `PrintJob` entity, `PrintJobsBloc` (`PrintJobUpdated`, keeps `maxRecentJobs`), `RecentJobsSection`.
- To do: job repository, download + SHA-256, native printing, status reporting.
