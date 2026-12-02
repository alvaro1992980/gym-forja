import { HttpStatus, Injectable, Logger } from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { randomUUID } from 'node:crypto';
import { ClockService } from '../../common/clock/clock.service';
import { AppException } from '../../common/errors/app.exception';
import { ErrorCode } from '../../common/errors/error-codes';
import {
  ACTIVATION_CODE_ALPHABET,
  ACTIVATION_CODE_LENGTH,
  ACTIVATION_CODE_TTL_MINUTES,
  generateActivationCode,
  hashActivationCode,
  normalizeActivationCode,
} from '../../common/security/activation-code';
import { AppConfigService } from '../../config/app-config.service';
import { PrismaService } from '../../prisma/prisma.service';
import { AuthResponseDto } from './dto';
import { TokensService } from './tokens.service';

type Db = PrismaService | Prisma.TransactionClient;

/** Failed activations allowed per minute across all clients before every attempt gets 429. */
export const ACTIVATION_GLOBAL_FAILURES_PER_MINUTE = 20;
const WINDOW_MS = 60_000;
const MAX_ISSUE_TRIES = 20;
const CODE_RE = new RegExp(`^[${ACTIVATION_CODE_ALPHABET}]{${ACTIVATION_CODE_LENGTH}}$`);

export interface IssuedActivationCode {
  code: string;
  expiresAt: Date;
}

/**
 * [R-46] [R-47] [R-48] Members sign in with a short single-use code the admin gives them.
 * Using a code starts the member's only session: every other session and device is removed.
 */
@Injectable()
export class ActivationService {
  private readonly logger = new Logger(ActivationService.name);
  /**
   * Times of recent failed activations. In memory: v1 runs one API instance
   * (docs/DECISIONS.md). Together with the per-IP throttle it caps guessing a 4-character code.
   */
  private failures: number[] = [];

  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokensService,
    private readonly clock: ClockService,
    private readonly config: AppConfigService,
  ) {}

  /**
   * [R-46] New code for a member; their unused codes are voided. Generating a code does not end
   * the current session: using it does [R-48].
   */
  async issueFor(
    memberId: string,
    issuedById: string,
    db: Db = this.prisma,
  ): Promise<IssuedActivationCode> {
    const now = this.clock.now();
    await db.activationCode.updateMany({
      where: { userId: memberId, usedAt: null, voidedAt: null },
      data: { voidedAt: now },
    });
    const expiresAt = new Date(now.getTime() + ACTIVATION_CODE_TTL_MINUTES * 60_000);
    for (let i = 0; i < MAX_ISSUE_TRIES; i++) {
      const code = generateActivationCode();
      const codeHash = this.hash(code);
      // A code is unique among live codes only (4 characters are reused over time).
      const taken = await db.activationCode.findFirst({
        where: { codeHash, usedAt: null, voidedAt: null, expiresAt: { gt: now } },
        select: { id: true },
      });
      if (taken) continue;
      await db.activationCode.create({
        data: { userId: memberId, codeHash, expiresAt, createdById: issuedById },
      });
      return { code, expiresAt };
    }
    throw new AppException(HttpStatus.SERVICE_UNAVAILABLE, ErrorCode.SERVICE_UNAVAILABLE);
  }

  /** [R-47] POST /auth/activate: a valid code signs the member in on this phone. */
  async activate(rawCode: string): Promise<AuthResponseDto> {
    const now = this.clock.now();
    this.assertNotLockedOut(now.getTime());

    const code = normalizeActivationCode(rawCode);
    const found = CODE_RE.test(code)
      ? await this.prisma.activationCode.findFirst({
          where: {
            codeHash: this.hash(code),
            usedAt: null,
            voidedAt: null,
            expiresAt: { gt: now },
          },
          include: { user: true },
        })
      : null;
    if (!found || found.user.role !== Role.MEMBER) throw this.fail(now.getTime());
    if (!found.user.isActive) {
      throw new AppException(HttpStatus.FORBIDDEN, ErrorCode.ACCOUNT_INACTIVE);
    }

    const result = await this.prisma.$transaction(async (tx) => {
      // Conditional: two phones racing with the same code → only one wins.
      const { count } = await tx.activationCode.updateMany({
        where: { id: found.id, usedAt: null, voidedAt: null },
        data: { usedAt: now },
      });
      if (count === 0) return null;
      // [R-48] One session per member: the previous phone is signed out and loses its pushes.
      await this.tokens.revokeAllForUser(found.userId, tx);
      await tx.device.deleteMany({ where: { userId: found.userId } });
      const sessionId = randomUUID();
      const user = await tx.user.update({
        where: { id: found.userId },
        data: { activeSessionId: sessionId, activatedAt: now, mustChangePassword: false },
      });
      return this.tokens.issue(user, tx, sessionId);
    });
    if (!result) throw this.fail(now.getTime());
    return result;
  }

  private hash(code: string): string {
    return hashActivationCode(code, this.config.get('JWT_ACCESS_SECRET'));
  }

  private recentFailures(nowMs: number): number[] {
    this.failures = this.failures.filter((t) => nowMs - t < WINDOW_MS);
    return this.failures;
  }

  private assertNotLockedOut(nowMs: number): void {
    if (this.recentFailures(nowMs).length >= ACTIVATION_GLOBAL_FAILURES_PER_MINUTE) {
      throw new AppException(HttpStatus.TOO_MANY_REQUESTS, ErrorCode.TOO_MANY_REQUESTS);
    }
  }

  private fail(nowMs: number): AppException {
    this.failures.push(nowMs);
    if (this.recentFailures(nowMs).length === ACTIVATION_GLOBAL_FAILURES_PER_MINUTE) {
      this.logger.warn('Too many failed activation codes; activation paused for a minute');
    }
    return new AppException(HttpStatus.UNAUTHORIZED, ErrorCode.INVALID_ACTIVATION_CODE);
  }
}
