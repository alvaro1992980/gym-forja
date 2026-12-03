/**
 * Demo data (docs/PLAN.md D9): 40 members with about 3 months of payments and check-ins,
 * ending today. Run after `npx prisma db seed`. Never in production.
 *
 * Run: npm run seed:demo
 */
import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import { seedDemo } from './seed-demo-core';

async function main(): Promise<void> {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('seed:demo refuses to run with NODE_ENV=production');
  }
  const prisma = new PrismaClient();
  try {
    await seedDemo(prisma, {
      now: new Date(),
      timeZone: process.env.GYM_TIMEZONE?.trim() || 'America/La_Paz',
      log: (msg) => console.log(msg),
    });
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((error: unknown) => {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
});
