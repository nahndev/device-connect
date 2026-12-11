/// Pairing code format agreed with Leaneo (spec A2): Crockford Base32 without I, L, O, U.
const pairingCodeLength = 9;
const pairingCodeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// Characters per group when shown, e.g. `XXX-XXX-XXX`.
const pairingCodeGroupSize = 3;

/// Browser pairing (OAuth + PKCE, spec §4.1) returns to `leaneo-connect:/auth`; client id comes from `AppConfig`.
const deepLinkScheme = 'leaneo-connect';
const deepLinkCallbackPath = '/auth';
const oauthScope = 'print';
