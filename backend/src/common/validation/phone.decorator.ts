import { applyDecorators } from '@nestjs/common';
import { ApiProperty } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsString, Matches, ValidateBy } from 'class-validator';
import { isValidAccountPhone, NORMALIZED_PHONE_RE, normalizePhone } from '../phone/phone';

const normalize = Transform(({ value }: { value: unknown }) =>
  typeof value === 'string' ? (normalizePhone(value) ?? value) : value,
);

/**
 * [R-40] DTO field holding a phone number used to sign in: accepts any common format and
 * normalizes it (+591 default). Lenient on purpose, so older accounts keep working; new
 * and edited accounts use IsAccountPhone. Invalid numbers fail validation (400).
 */
export function IsPhone() {
  return applyDecorators(
    ApiProperty({ example: '71234567', description: 'Normalized to +59171234567 [R-40]' }),
    normalize,
    IsString(),
    Matches(NORMALIZED_PHONE_RE, { message: 'phone must be a valid phone number' }),
  );
}

/**
 * [R-40] Phone of a new or edited account: normalized like IsPhone, plus the national
 * format when known (Bolivia: 8 digits starting with 2–7).
 */
export function IsAccountPhone() {
  return applyDecorators(
    ApiProperty({
      example: '71234567',
      description: 'Normalized to +59171234567 [R-40]; +591 numbers need 8 digits',
    }),
    normalize,
    IsString(),
    ValidateBy({
      name: 'isAccountPhone',
      validator: {
        validate: (value: unknown) => typeof value === 'string' && isValidAccountPhone(value),
        defaultMessage: () => 'phone must be a valid phone number (8 digits for +591)',
      },
    }),
  );
}
