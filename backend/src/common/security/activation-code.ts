import { createHmac, randomInt } from 'node:crypto';

/**
 * [R-46] Characters for activation codes: uppercase letters and digits without the ambiguous
 * ones (0/O, 1/I/L), so a code can be read aloud or typed from a photo. 31 characters.
 */
export const ACTIVATION_CODE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/** [R-46] Code length (31^4 ≈ 923k combinations; see the brute-force guard in ActivationService). */
export const ACTIVATION_CODE_LENGTH = 4;

/** [R-46] Minutes a code stays valid before it is used. */
export const ACTIVATION_CODE_TTL_MINUTES = 15;

/** [R-46] Cryptographically random activation code, e.g. "K7MP". */
export function generateActivationCode(length: number = ACTIVATION_CODE_LENGTH): string {
  let code = '';
  for (let i = 0; i < length; i++) {
    code += ACTIVATION_CODE_ALPHABET[randomInt(ACTIVATION_CODE_ALPHABET.length)];
  }
  return code;
}

/** What the member typed → canonical form: uppercase, without spaces or dashes. */
export function normalizeActivationCode(input: string): string {
  return input.replace(/[\s-]/g, '').toUpperCase();
}

/**
 * Only an HMAC of the code is stored. The key is derived from the access-token secret with a
 * fixed label, so a database dump alone cannot be matched against the 923k possible codes.
 */
export function hashActivationCode(code: string, secret: string): string {
  return createHmac('sha256', `activation-code:${secret}`)
    .update(normalizeActivationCode(code))
    .digest('hex');
}
