// Mock REST API for Device Connect (Windows app) local development.
// Stands in for the real PHP/Symfony backend. Endpoints match config/local.env.
// State lives in memory only and resets on restart.

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const express = require('express');

const PORT = process.env.PORT || 8000;
const MERCURE_PORT = process.env.MERCURE_PORT || 51338;
const MERCURE_HEARTBEAT_MS = 15 * 1000;
const MERCURE_HISTORY_SIZE = 200;
const JOB_MAX_ATTEMPTS = 3;
// Retry delays after a failed attempt (spec §4.2: +30 s, then +2 min); MOCK_FAST_RETRY=1 shortens them to seconds.
const JOB_RETRY_DELAYS_MS = process.env.MOCK_FAST_RETRY ? [3 * 1000, 6 * 1000] : [30 * 1000, 2 * 60 * 1000];
const TOKEN_TTL_SECONDS = 15 * 60;
const PAIRING_CODE_TTL_MS = 15 * 60 * 1000;
const PAIRING_CODE_ALPHABET = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'; // Crockford Base32, no I L O U
const PAIRING_CODE_LENGTH = 9;
const PAIRING_RATE_LIMIT_MAX_ATTEMPTS = 5;
const PAIRING_RATE_LIMIT_WINDOW_MS = 15 * 60 * 1000;
const SAMPLE_PDF_PATH = path.join(__dirname, 'files', 'sample.pdf');

const app = express();
app.use(express.json());
app.use(express.urlencoded({ extended: false }));
app.use((req, res, next) => {
  console.log(`${new Date().toISOString()} ${req.method} ${req.originalUrl}`);
  next();
});
app.use(express.static(path.join(__dirname, 'public')));

// ---------------------------------------------------------------------------
// In-memory state
// ---------------------------------------------------------------------------

/** @type {Map<string, {connectId: string, connectName: string, customerName: string, siteName: string, deviceName: string, revoked: boolean, pairedAt: string}>} */
const devices = new Map();

/** @type {Map<string, {connectId: string, expiresAt: number}>} */
const tokens = new Map();

/** Mercure subscriber tokens (real backend: JWT signed with the hub key). @type {Map<string, string>} token -> connectId */
const mercureTokens = new Map();

/** Open SSE streams per Connect. @type {Map<string, Set<import('express').Response>>} */
const mercureSubscribers = new Map();

/** Recent events, replayed after `Last-Event-ID`. @type {Array<{id: string, connectId: string, type: string, data: string}>} */
const mercureHistory = [];

/** Status: pending → printing → printed / failed (retried while attempt < maxAttempts) / cancelled.
 * @type {Map<string, {id: string, connectId: string, documentName: string, printerId: string, printerName: string, sha256: string, createdAt: string, status: string, attempt: number, maxAttempts: number, errorCode: string | null, nextAttemptAt: string | null, retryTimer: NodeJS.Timeout | null}>} */
const jobs = new Map();

/** Per Connect, printers by id. @type {Map<string, Map<string, {id: string, windowsName: string, status: string, displayName: string, enabled: boolean, updatedAt: string}>>} */
const printersByDevice = new Map();

/** @type {Map<string, {createdAt: number, expiresAt: number, used: boolean, usedAt: number | null}>} */
const pairingCodes = new Map();

/** @type {Map<string, {count: number, windowStart: number}>} */
const pairingRateLimits = new Map();

let currentPairingCode = null;

const FIXED_TEST_CODES = {
  '000000000': { status: 429, error: 'RATE_LIMITED', message: 'Too many attempts from this IP, try again later.' },
  '111111111': { status: 404, error: 'INVALID_PAIRING_CODE', message: 'Pairing code not found.' },
  '222222222': { status: 410, error: 'PAIRING_CODE_EXPIRED', message: 'This pairing code has expired.' },
  '333333333': { status: 409, error: 'PAIRING_CODE_ALREADY_USED', message: 'This pairing code was already used.' },
};

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function errorResponse(res, status, error, message) {
  return res.status(status).json({ error, message });
}

function normalizePairingCode(raw) {
  return String(raw ?? '').toUpperCase().replace(/-/g, '');
}

function formatPairingCode(code) {
  return (code.match(/.{1,3}/g) ?? [code]).join('-');
}

function generatePairingCode() {
  let code;
  do {
    code = Array.from(
      { length: PAIRING_CODE_LENGTH },
      () => PAIRING_CODE_ALPHABET[crypto.randomInt(PAIRING_CODE_ALPHABET.length)],
    ).join('');
  } while (pairingCodes.has(code));

  const now = Date.now();
  pairingCodes.set(code, { createdAt: now, expiresAt: now + PAIRING_CODE_TTL_MS, used: false, usedAt: null });
  currentPairingCode = code;
  return describePairingCode(code);
}

function describePairingCode(code) {
  const entry = pairingCodes.get(code);
  if (!entry) return null;
  return {
    code,
    formatted: formatPairingCode(code),
    createdAt: new Date(entry.createdAt).toISOString(),
    expiresAt: new Date(entry.expiresAt).toISOString(),
    used: entry.used,
  };
}

function checkPairingRateLimit(ip) {
  const now = Date.now();
  const entry = pairingRateLimits.get(ip);
  if (!entry || now - entry.windowStart > PAIRING_RATE_LIMIT_WINDOW_MS) {
    pairingRateLimits.set(ip, { count: 0, windowStart: now });
    return true;
  }
  return entry.count < PAIRING_RATE_LIMIT_MAX_ATTEMPTS;
}

function recordPairingFailure(ip) {
  const entry = pairingRateLimits.get(ip);
  if (entry) entry.count += 1;
}

function sha256File(filePath) {
  return crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
}

function requireBearerToken(req, res, next) {
  const header = req.get('authorization') ?? '';
  const [scheme, value] = header.split(' ');
  if (scheme !== 'Bearer' || !value) {
    return errorResponse(res, 401, 'UNAUTHORIZED', 'Missing bearer token.');
  }
  const entry = tokens.get(value);
  if (!entry) {
    return errorResponse(res, 401, 'INVALID_TOKEN', 'Token unknown or expired.');
  }
  if (entry.expiresAt < Date.now()) {
    tokens.delete(value);
    return errorResponse(res, 401, 'TOKEN_EXPIRED', 'Token expired, request a new one.');
  }
  const device = devices.get(entry.connectId);
  if (!device || device.revoked) {
    return errorResponse(res, 401, 'DEVICE_REVOKED', 'Device has been unpaired.');
  }
  req.connectId = entry.connectId;
  next();
}

// ---------------------------------------------------------------------------
// Pairing codes — shown on the dashboard (public/index.html) so a developer
// can type one into the app's PairingPage, same as an admin would in the web app.
// ---------------------------------------------------------------------------

app.get('/mock/pairing-codes/current', (req, res) => {
  if (!currentPairingCode) return res.json({ code: null });
  const info = describePairingCode(currentPairingCode);
  if (!info || info.used || new Date(info.expiresAt).getTime() < Date.now()) {
    return res.json({ code: null });
  }
  return res.json(info);
});

app.post('/mock/pairing-codes', (req, res) => {
  res.status(201).json(generatePairingCode());
});

// ---------------------------------------------------------------------------
// Diagnostics: ConnectionCheckButton sends HEAD to SERVER_API_URL (spec A6).
// Any HTTP response, even a 404 on /api/connect, means reachable (docs/diagnostics.md).
// ---------------------------------------------------------------------------

app.get('/api/status', (req, res) => {
  res.json({ name: 'device-connect-mock-server', status: 'ok', devices: devices.size, jobs: jobs.size });
});

// ---------------------------------------------------------------------------
// DeviceService.pair — /api/connect/pair (spec §4.1, stage 1 + 2 combined for the
// code-based flow: validates the pairing code and registers the device).
// ---------------------------------------------------------------------------

app.post('/api/connect/pair', (req, res) => {
  const { code, authorizationCode, publicKey, device } = req.body ?? {};
  if (authorizationCode !== undefined) return pairWithAuthorizationCode(req, res);
  const normalized = normalizePairingCode(code);
  const ip = req.ip;

  if (!normalized || normalized.length !== PAIRING_CODE_LENGTH) {
    return errorResponse(res, 400, 'INVALID_PAIRING_CODE', `Pairing code must be ${PAIRING_CODE_LENGTH} characters.`);
  }

  // Fixed test codes let the UI exercise every error path without regenerating one.
  const fixed = FIXED_TEST_CODES[normalized];
  if (fixed) {
    return errorResponse(res, fixed.status, fixed.error, fixed.message);
  }

  if (!checkPairingRateLimit(ip)) {
    return errorResponse(res, 429, 'RATE_LIMITED', 'Too many attempts from this IP, try again later.');
  }

  const entry = pairingCodes.get(normalized);
  if (!entry) {
    recordPairingFailure(ip);
    return errorResponse(res, 404, 'INVALID_PAIRING_CODE', 'Pairing code not found.');
  }
  if (entry.used) {
    recordPairingFailure(ip);
    return errorResponse(res, 409, 'PAIRING_CODE_ALREADY_USED', 'This pairing code was already used.');
  }
  if (entry.expiresAt < Date.now()) {
    recordPairingFailure(ip);
    return errorResponse(res, 410, 'PAIRING_CODE_EXPIRED', 'This pairing code has expired.');
  }

  entry.used = true;
  entry.usedAt = Date.now();

  return registerDevice(res, { device, publicKey, siteName: MOCK_SITES[0] });
});

/** Stage 2 of §4.1, shared by both tickets: creates the Connect and returns its identity. */
function registerDevice(res, { device, publicKey, siteName }) {
  const connectId = crypto.randomUUID();
  const record = {
    connectId,
    connectName: device?.name ?? 'Leaneo Connect',
    customerName: 'Demo Khach Hang',
    siteName,
    deviceName: device?.name ?? 'Unknown device',
    publicKey: publicKey ?? null,
    revoked: false,
    pairedAt: new Date().toISOString(),
  };
  devices.set(connectId, record);
  printersByDevice.set(connectId, new Map());

  return res.status(201).json({
    connectId: record.connectId,
    connectName: record.connectName,
    customerName: record.customerName,
    siteName: record.siteName,
    pairedAt: record.pairedAt,
  });
}

// ---------------------------------------------------------------------------
// Browser pairing (spec §4.1, OAuth 2.0 authorization code + PKCE S256).
// GET SERVER_CONNECT_PAGE_URL (/settings/printing/connect) shows the site picker; "Kết nối" redirects to
// redirect_uri?code&state, "Huỷ" to redirect_uri?error=access_denied&state. The app then sends
// {authorizationCode, codeVerifier, redirectUri} to /api/connect/pair, which checks the PKCE verifier.
// ---------------------------------------------------------------------------

const MOCK_SITES = ['Chi nhanh Ha Noi', 'Chi nhanh Ho Chi Minh'];
const OAUTH_CLIENT_ID = 'leaneo-connect';
const OAUTH_REDIRECT_URI = 'leaneo-connect:/auth';
const AUTHORIZATION_CODE_TTL_MS = 5 * 60 * 1000;

/** @type {Map<string, {codeChallenge: string, redirectUri: string, siteName: string, expiresAt: number, used: boolean}>} */
const authorizationCodes = new Map();

function escapeHtml(value) {
  return String(value).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
}

app.get('/settings/printing/connect', (req, res) => {
  const { client_id: clientId, redirect_uri: redirectUri, state, code_challenge: challenge } = req.query;
  if (clientId !== OAUTH_CLIENT_ID || redirectUri !== OAUTH_REDIRECT_URI || !state || !challenge
      || req.query.code_challenge_method !== 'S256' || req.query.response_type !== 'code') {
    return res.status(400).type('text').send('Invalid authorization request (client_id, redirect_uri, state, S256 challenge).');
  }
  const hidden = ['redirect_uri', 'state', 'code_challenge']
    .map((name) => `<input type="hidden" name="${name}" value="${escapeHtml(req.query[name])}">`)
    .join('');
  const options = MOCK_SITES.map((site) => `<option>${escapeHtml(site)}</option>`).join('');
  res.type('html').send(`<!doctype html><meta charset="utf-8"><title>Kết nối Leaneo Connect</title>
<body style="font-family: sans-serif; max-width: 420px; margin: 64px auto">
<h2>Kết nối Leaneo Connect</h2>
<p>Demo Khach Hang — chọn site sẽ nhận lệnh in trên máy tính này.</p>
<form method="post">${hidden}
  <p><select name="site" style="width: 100%; padding: 8px">${options}</select></p>
  <button name="decision" value="allow" style="padding: 8px 16px">Kết nối</button>
  <button name="decision" value="deny" style="padding: 8px 16px">Huỷ</button>
</form></body>`);
});

app.post('/settings/printing/connect', (req, res) => {
  const { redirect_uri: redirectUri, state, code_challenge: codeChallenge, site, decision } = req.body ?? {};
  if (redirectUri !== OAUTH_REDIRECT_URI || !state || !codeChallenge) {
    return res.status(400).type('text').send('Invalid form.');
  }
  const back = new URL(redirectUri);
  back.searchParams.set('state', state);
  if (decision !== 'allow') {
    back.searchParams.set('error', 'access_denied');
  } else {
    const code = crypto.randomBytes(24).toString('base64url');
    authorizationCodes.set(code, {
      codeChallenge,
      redirectUri,
      siteName: MOCK_SITES.includes(site) ? site : MOCK_SITES[0],
      expiresAt: Date.now() + AUTHORIZATION_CODE_TTL_MS,
      used: false,
    });
    back.searchParams.set('code', code);
  }
  console.log(`  browser pairing: ${decision === 'allow' ? 'code issued' : 'denied'}, back to ${back.protocol}`);
  return res.redirect(302, back.toString());
});

function pairWithAuthorizationCode(req, res) {
  const { authorizationCode, codeVerifier, redirectUri, publicKey, device } = req.body ?? {};
  const entry = authorizationCodes.get(authorizationCode);
  if (!entry || entry.used || entry.expiresAt < Date.now() || entry.redirectUri !== redirectUri) {
    return errorResponse(res, 400, 'INVALID_GRANT', 'Authorization code unknown, used, expired or for another redirect.');
  }
  const challenge = crypto.createHash('sha256').update(codeVerifier ?? '', 'ascii').digest('base64url');
  if (challenge !== entry.codeChallenge) {
    return errorResponse(res, 400, 'INVALID_GRANT', 'PKCE verifier does not match the challenge.');
  }
  entry.used = true;
  return registerDevice(res, { device, publicKey, siteName: entry.siteName });
}

// ---------------------------------------------------------------------------
// DeviceService.requestToken — /api/connect/token (spec §4.1). OAuth 2.0 form:
// grant_type=client_credentials, client_id=<connectId>, client_assertion (private_key_jwt, RFC 7523).
// The mock does not verify the JWT signature, only that client_id is known.
// ---------------------------------------------------------------------------

app.post('/api/connect/token', (req, res) => {
  const { grant_type: grantType, client_id: connectId } = req.body ?? {};
  if (grantType !== 'client_credentials') {
    return errorResponse(res, 400, 'unsupported_grant_type', 'Only client_credentials is supported.');
  }
  const device = devices.get(connectId);
  if (!device) {
    return errorResponse(res, 401, 'invalid_client', 'Unknown client_id.');
  }
  if (device.revoked) {
    return errorResponse(res, 401, 'DEVICE_REVOKED', 'Device has been unpaired.');
  }

  const accessToken = `mock_at_${crypto.randomBytes(16).toString('hex')}`;
  tokens.set(accessToken, { connectId, expiresAt: Date.now() + TOKEN_TTL_SECONDS * 1000 });

  // Real backend: a JWT signed with the hub key, claim mercure.subscribe = ['/connect/<connectId>'].
  const mercureToken = `mock_mt_${crypto.randomBytes(16).toString('hex')}`;
  mercureTokens.set(mercureToken, connectId);

  return res.json({
    access_token: accessToken,
    token_type: 'Bearer',
    expires_in: TOKEN_TTL_SECONDS,
    mercure_token: mercureToken,
  });
});

// ---------------------------------------------------------------------------
// PrintJobsService.jobDetail — /api/connect/jobs/:jobId (spec §4.2).
// ---------------------------------------------------------------------------

app.get('/api/connect/jobs/:jobId', requireBearerToken, (req, res) => {
  const job = jobs.get(req.params.jobId);
  if (!job || job.connectId !== req.connectId) {
    return errorResponse(res, 404, 'JOB_NOT_FOUND', 'No such job.');
  }
  return res.json({
    id: job.id,
    documentName: job.documentName,
    printerId: job.printerId,
    printerName: job.printerName,
    fileUrl: `http://localhost:${PORT}/files/${job.id}.pdf`,
    sha256: job.sha256,
    attempt: job.attempt,
    maxAttempts: job.maxAttempts,
  });
});

// ---------------------------------------------------------------------------
// PrintJobsService.pendingJobIds — GET /api/connect/jobs?status=pending (spec §4.2), after each reconnect.
// ---------------------------------------------------------------------------

app.get('/api/connect/jobs', requireBearerToken, (req, res) => {
  const status = req.query.status ?? 'pending';
  const list = [...jobs.values()].filter((job) => job.connectId === req.connectId && job.status === status);
  return res.json({ jobs: list.map((job) => ({ id: job.id })) });
});

app.get('/files/:jobId.pdf', (req, res) => {
  if (!fs.existsSync(SAMPLE_PDF_PATH)) {
    return res.status(404).send('Sample PDF missing.');
  }
  res.type('application/pdf').sendFile(SAMPLE_PDF_PATH);
});

// ---------------------------------------------------------------------------
// PrintJobsService.reportStatus — /api/connect/jobs/:jobId/status (spec §4.2).
// ---------------------------------------------------------------------------

const VALID_STATUSES = new Set(['printing', 'printed', 'failed']);

app.post('/api/connect/jobs/:jobId/status', requireBearerToken, (req, res) => {
  const job = jobs.get(req.params.jobId);
  if (!job || job.connectId !== req.connectId) {
    return errorResponse(res, 404, 'JOB_NOT_FOUND', 'No such job.');
  }
  if (job.status === 'cancelled') {
    return errorResponse(res, 409, 'JOB_CANCELLED', 'The job was cancelled.');
  }
  const { status, errorCode, message } = req.body ?? {};
  if (!VALID_STATUSES.has(status)) {
    return errorResponse(res, 400, 'INVALID_STATUS', `status must be one of ${[...VALID_STATUSES].join(', ')}.`);
  }
  job.status = status;
  job.errorCode = errorCode ?? null;
  console.log(`  job ${job.id} -> ${status}${errorCode ? ` (${errorCode}${message ? `: ${message}` : ''})` : ''}`);
  if (status !== 'failed') return res.status(204).send();
  // The Connect shows when the job is printed again, and can cancel it (POST /jobs/:jobId/cancel).
  return res.json({ nextAttemptAt: scheduleJobRetry(job) });
});

// PrintJobsService.cancel — the Connect cancels a job, e.g. a scheduled retry. 409 once it is printing or printed.
app.post('/api/connect/jobs/:jobId/cancel', requireBearerToken, (req, res) => {
  const job = jobs.get(req.params.jobId);
  if (!job || job.connectId !== req.connectId) {
    return errorResponse(res, 404, 'JOB_NOT_FOUND', 'No such job.');
  }
  if (job.status === 'printing' || job.status === 'printed') {
    return errorResponse(res, 409, 'JOB_NOT_CANCELLABLE', `The job is ${job.status}.`);
  }
  cancelJob(job);
  return res.status(204).send();
});

// Leaneo retries a failed job (spec §4.2): back to pending and pushed again, up to JOB_MAX_ATTEMPTS attempts.
// Returns when (ISO), or null after the last attempt.
function scheduleJobRetry(job) {
  if (job.attempt >= job.maxAttempts) {
    console.log(`  job ${job.id} failed for good after ${job.attempt} attempts`);
    job.nextAttemptAt = null;
    return null;
  }
  const delay = JOB_RETRY_DELAYS_MS[job.attempt - 1] ?? JOB_RETRY_DELAYS_MS.at(-1);
  console.log(`  job ${job.id} retried in ${delay / 1000} s`);
  job.nextAttemptAt = new Date(Date.now() + delay).toISOString();
  job.retryTimer = setTimeout(() => {
    job.retryTimer = null;
    job.nextAttemptAt = null;
    if (job.status !== 'failed') return;
    job.attempt += 1;
    job.status = 'pending';
    publishMercure(job.connectId, 'job.created', { jobId: job.id });
  }, delay);
  return job.nextAttemptAt;
}

// ---------------------------------------------------------------------------
// PrintersService.sync — /api/connect/printers/sync (spec A4, B3). Last change wins: displayName / enabled are
// only sent when changed on the Connect, so whatever reaches the server last is kept. `full` marks printers
// missing from the list as notFound (never deleted). Returns every known printer's settings.
// ---------------------------------------------------------------------------

app.post('/api/connect/printers/sync', requireBearerToken, (req, res) => {
  const { full, printers } = req.body ?? {};
  if (!Array.isArray(printers)) {
    return errorResponse(res, 400, 'INVALID_BODY', 'printers must be an array.');
  }
  const known = printersByDevice.get(req.connectId) ?? new Map();
  const now = new Date().toISOString();
  for (const item of printers) {
    const current = known.get(item.id);
    known.set(item.id, {
      id: item.id,
      windowsName: item.windowsName,
      status: item.status,
      displayName: item.displayName ?? current?.displayName ?? item.windowsName,
      enabled: item.enabled ?? current?.enabled ?? true,
      updatedAt: item.displayName !== undefined || item.enabled !== undefined ? now : current?.updatedAt ?? now,
    });
  }
  if (full) {
    const sent = new Set(printers.map((p) => p.id));
    for (const printer of known.values()) {
      if (!sent.has(printer.id)) printer.status = 'notFound';
    }
  }
  printersByDevice.set(req.connectId, known);
  return res.json({ printers: [...known.values()].map(printerSettings) });
});

function printerSettings(printer) {
  return { id: printer.id, displayName: printer.displayName, enabled: printer.enabled };
}

// ---------------------------------------------------------------------------
// DeviceService.unpair — /api/connect/unpair (spec §4.1): the Connect leaves; its streams close.
// ---------------------------------------------------------------------------

app.post('/api/connect/unpair', requireBearerToken, (req, res) => {
  const device = devices.get(req.connectId);
  device.revoked = true;
  closeMercureStreams(req.connectId);
  return res.status(204).send();
});

// ---------------------------------------------------------------------------
// Mercure hub — GET /.well-known/mercure?topic=/connect/<connectId> (spec §4.2), on MERCURE_PORT
// (MERCURE_HUB_URL in config/local.env) and on PORT. Bearer = mercure_token from /token.
// Replays events after `Last-Event-ID`, sends a heartbeat comment every 15 s.
// ---------------------------------------------------------------------------

function mercureHub(req, res) {
  const [scheme, token] = (req.get('authorization') ?? '').split(' ');
  const connectId = scheme === 'Bearer' ? mercureTokens.get(token) : undefined;
  const device = connectId ? devices.get(connectId) : undefined;
  if (!device || device.revoked) {
    return res.status(401).send('Unauthorized');
  }
  if (req.query.topic !== `/connect/${connectId}`) {
    return res.status(403).send('Forbidden topic');
  }

  res.set({ 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache', Connection: 'keep-alive' });
  res.flushHeaders();

  const lastEventId = req.get('last-event-id');
  const from = lastEventId ? mercureHistory.findIndex((e) => e.id === lastEventId) + 1 : mercureHistory.length;
  for (const event of mercureHistory.slice(from)) {
    if (event.connectId === connectId) writeMercureEvent(res, event);
  }

  const streams = mercureSubscribers.get(connectId) ?? new Set();
  streams.add(res);
  mercureSubscribers.set(connectId, streams);
  const heartbeat = setInterval(() => res.write(':\n\n'), MERCURE_HEARTBEAT_MS);
  console.log(`  mercure: ${connectId} subscribed (${streams.size} open)`);
  req.on('close', () => {
    clearInterval(heartbeat);
    streams.delete(res);
  });
}

function writeMercureEvent(res, event) {
  res.write(`id: ${event.id}\nevent: ${event.type}\ndata: ${event.data}\n\n`);
}

function publishMercure(connectId, type, payload) {
  const event = { id: crypto.randomUUID(), connectId, type, data: JSON.stringify(payload) };
  mercureHistory.push(event);
  if (mercureHistory.length > MERCURE_HISTORY_SIZE) mercureHistory.shift();
  const streams = mercureSubscribers.get(connectId) ?? new Set();
  for (const res of streams) writeMercureEvent(res, event);
  console.log(`  mercure: ${type} -> ${connectId} (${streams.size} open)`);
  return event;
}

function closeMercureStreams(connectId) {
  for (const res of mercureSubscribers.get(connectId) ?? []) res.end();
  mercureSubscribers.delete(connectId);
}

app.get('/.well-known/mercure', mercureHub);

// ---------------------------------------------------------------------------
// /mock/* — dev-only helpers, not part of the real API contract.
// Use these to drive scenarios the real Mercure push would normally trigger.
// ---------------------------------------------------------------------------

app.get('/mock/state', (req, res) => {
  res.json({
    devices: [...devices.values()].map((device) => ({
      ...device,
      mercureStreams: mercureSubscribers.get(device.connectId)?.size ?? 0,
    })),
    jobs: [...jobs.values()].map(publicJob),
    printersByDevice: Object.fromEntries([...printersByDevice].map(([id, printers]) => [id, [...printers.values()]])),
    activeTokens: tokens.size,
    currentPairingCode: currentPairingCode ? describePairingCode(currentPairingCode) : null,
  });
});

// Creates a job and pushes job.created. Without printerId it targets the first synced printer of the Connect.
app.post('/mock/jobs', (req, res) => {
  const { connectId, documentName = 'Sample.pdf' } = req.body ?? {};
  if (!devices.has(connectId)) {
    return errorResponse(res, 404, 'DEVICE_NOT_FOUND', 'Pair a device first, then pass its connectId.');
  }
  const printer = req.body?.printerId
    ? printersByDevice.get(connectId)?.get(req.body.printerId)
    : [...(printersByDevice.get(connectId)?.values() ?? [])][0];
  const printerId = req.body?.printerId ?? printer?.id;
  if (!printerId) {
    return errorResponse(res, 400, 'NO_PRINTER', 'No printer synced yet: start the app, or pass printerId.');
  }
  if (!fs.existsSync(SAMPLE_PDF_PATH)) {
    return errorResponse(res, 500, 'SAMPLE_PDF_MISSING', `Expected a sample PDF at ${SAMPLE_PDF_PATH}.`);
  }
  const id = crypto.randomUUID();
  const job = {
    id,
    connectId,
    documentName,
    printerId,
    printerName: req.body?.printerName ?? printer?.displayName ?? 'Mock Printer',
    sha256: sha256File(SAMPLE_PDF_PATH),
    createdAt: new Date().toISOString(),
    status: 'pending',
    attempt: 1,
    maxAttempts: JOB_MAX_ATTEMPTS,
    errorCode: null,
    nextAttemptAt: null,
    retryTimer: null,
  };
  jobs.set(id, job);
  console.log(`  created ${id} for ${connectId} (fetch via GET /api/connect/jobs/${id})`);
  publishMercure(connectId, 'job.created', { jobId: id });
  return res.status(201).json(publicJob(job));
});

// Cancels a job in Leaneo: later status reports get 409 JOB_CANCELLED, no more retries.
app.post('/mock/jobs/:jobId/cancel', (req, res) => {
  const job = jobs.get(req.params.jobId);
  if (!job) {
    return errorResponse(res, 404, 'JOB_NOT_FOUND', 'No such job.');
  }
  cancelJob(job);
  return res.json(publicJob(job));
});

function cancelJob(job) {
  clearTimeout(job.retryTimer);
  job.retryTimer = null;
  job.nextAttemptAt = null;
  job.status = 'cancelled';
  console.log(`  job ${job.id} cancelled`);
}

function publicJob(job) {
  const { retryTimer, ...rest } = job;
  return rest;
}

app.post('/mock/devices/:connectId/revoke', (req, res) => {
  const device = devices.get(req.params.connectId);
  if (!device) {
    return errorResponse(res, 404, 'DEVICE_NOT_FOUND', 'No such device.');
  }
  device.revoked = true;
  closeMercureStreams(device.connectId);
  return res.json({ ok: true, connectId: device.connectId, revoked: true });
});

// Leaneo side of a printer setting (spec B3): change displayName / enabled, then push printer.config_changed.
app.post('/mock/printers/:printerId', (req, res) => {
  const { connectId, displayName, enabled } = req.body ?? {};
  const printer = printersByDevice.get(connectId)?.get(req.params.printerId);
  if (!printer) {
    return errorResponse(res, 404, 'PRINTER_NOT_FOUND', 'Unknown connectId or printerId; sync the printers first.');
  }
  if (displayName !== undefined) printer.displayName = displayName;
  if (enabled !== undefined) printer.enabled = enabled;
  printer.updatedAt = new Date().toISOString();
  publishMercure(connectId, 'printer.config_changed', { printers: [printerSettings(printer)] });
  return res.json(printer);
});

// Command from Leaneo to the Connect: {connectId, command: 'refresh' | 'testPage'}.
app.post('/mock/printers/:printerId/command', (req, res) => {
  const { connectId, command } = req.body ?? {};
  if (!devices.has(connectId) || !['refresh', 'testPage'].includes(command)) {
    return errorResponse(res, 400, 'INVALID_BODY', 'connectId of a paired device and command refresh or testPage are required.');
  }
  return res.status(201).json(publishMercure(connectId, 'printer.config_changed', { command, printerId: req.params.printerId }));
});

// Publishes any event, e.g. {connectId, type: 'printer.config_changed', data: {command: 'refresh', printerId}}.
app.post('/mock/publish', (req, res) => {
  const { connectId, type, data } = req.body ?? {};
  if (!devices.has(connectId) || !type) {
    return errorResponse(res, 400, 'INVALID_BODY', 'connectId of a paired device and type are required.');
  }
  return res.status(201).json(publishMercure(connectId, type, data ?? {}));
});

app.post('/mock/reset', (req, res) => {
  devices.clear();
  tokens.clear();
  mercureTokens.clear();
  for (const connectId of [...mercureSubscribers.keys()]) closeMercureStreams(connectId);
  mercureHistory.length = 0;
  for (const job of jobs.values()) clearTimeout(job.retryTimer);
  jobs.clear();
  printersByDevice.clear();
  pairingCodes.clear();
  authorizationCodes.clear();
  pairingRateLimits.clear();
  currentPairingCode = null;
  return res.json({ ok: true });
});

generatePairingCode();

const hub = express();
hub.get('/.well-known/mercure', mercureHub);
hub.listen(MERCURE_PORT, () => console.log(`Mercure hub: http://localhost:${MERCURE_PORT}/.well-known/mercure`));

app.listen(PORT, () => {
  console.log(`Device Connect mock server listening on http://localhost:${PORT}`);
  console.log(`Dashboard: http://localhost:${PORT}/  Pairing code: ${formatPairingCode(currentPairingCode)}`);
});
