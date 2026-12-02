import {
  ACTIVATION_CODE_ALPHABET,
  generateActivationCode,
  hashActivationCode,
  normalizeActivationCode,
} from './activation-code';

describe('[R-46] activation codes', () => {
  it('are 4 characters from the unambiguous alphabet', () => {
    for (let i = 0; i < 500; i++) {
      expect(generateActivationCode()).toMatch(/^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{4}$/);
    }
    expect(ACTIVATION_CODE_ALPHABET).toHaveLength(31);
    expect(ACTIVATION_CODE_ALPHABET).not.toMatch(/[0O1IL]/);
  });

  it('are random (every character of the alphabet shows up)', () => {
    const seen = new Set<string>();
    for (let i = 0; i < 1000; i++) for (const c of generateActivationCode()) seen.add(c);
    expect(seen.size).toBe(31);
  });

  it('accept what the member types: lowercase, spaces and dashes', () => {
    expect(normalizeActivationCode(' k7-m p ')).toBe('K7MP');
  });

  it('are stored as a keyed hash that ignores formatting', () => {
    const h = hashActivationCode('K7MP', 's'.repeat(32));
    expect(h).toMatch(/^[0-9a-f]{64}$/);
    expect(hashActivationCode('k7-mp', 's'.repeat(32))).toBe(h);
    expect(hashActivationCode('K7MP', 't'.repeat(32))).not.toBe(h);
  });
});
