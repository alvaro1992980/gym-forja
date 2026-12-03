import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { PaymentMethod, Tier } from '@prisma/client';
import { Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, Max, Min } from 'class-validator';
import { IsLocalDateString } from '../../common/validation/decorators';
import type { GroupBy } from './report-rules';
import { DEFAULT_EXPIRING_DAYS, MAX_EXPIRING_DAYS } from './report-rules';

// ---------------------------------------------------------------- queries

export class ReportRangeQueryDto {
  @ApiPropertyOptional({
    example: '2026-11-01',
    description: 'From this gym date (inclusive). Default: 6 months back by month, 30 days by day',
  })
  @IsOptional()
  @IsLocalDateString()
  from?: string;

  @ApiPropertyOptional({
    example: '2026-11-30',
    description: 'Up to this gym date (inclusive). Default: today',
  })
  @IsOptional()
  @IsLocalDateString()
  to?: string;
}

export class RevenueQueryDto extends ReportRangeQueryDto {
  @ApiPropertyOptional({ enum: ['day', 'month'], default: 'month' })
  @IsOptional()
  @IsIn(['day', 'month'])
  groupBy: GroupBy = 'month';
}

export class ExpiringQueryDto {
  @ApiPropertyOptional({
    default: DEFAULT_EXPIRING_DAYS,
    minimum: 1,
    maximum: MAX_EXPIRING_DAYS,
    description: 'Members with 1..days days left [R-02]',
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(MAX_EXPIRING_DAYS)
  days: number = DEFAULT_EXPIRING_DAYS;
}

// ---------------------------------------------------------------- outputs

export class ActiveMembersDto {
  @ApiProperty() BASIC: number;
  @ApiProperty() PLUS: number;
  @ApiProperty() PREMIUM: number;
  @ApiProperty() total: number;
}

export class DashboardDto {
  @ApiProperty({ description: 'Successful check-ins today (gym date)' })
  checkinsToday: number;

  @ApiProperty({ description: 'Distinct members checked in within the window [R-23]' })
  insideNow: number;

  @ApiProperty({ type: ActiveMembersDto, description: 'Active accounts, not expired [R-01]' })
  activeMembers: ActiveMembersDto;

  @ApiProperty({ description: 'Active accounts with 1–7 days left [R-02]' })
  expiringIn7Days: number;

  @ApiProperty({ description: 'Active accounts whose membership ended in the last 30 days' })
  expiredLast30Days: number;

  @ApiProperty({ example: '1500.00', description: 'Non-voided payments this calendar month' })
  revenueThisMonth: string;

  @ApiProperty({ example: '1350.00', description: 'Non-voided payments last calendar month' })
  revenueLastMonth: string;

  @ApiProperty({ example: 'BOB' }) currency: string;
}

export class AmountCountDto {
  @ApiProperty({ example: '450.00' }) amount: string;
  @ApiProperty() count: number;
}

export class RevenuePeriodDto extends AmountCountDto {
  @ApiProperty({ example: '2026-11', description: 'YYYY-MM by month, YYYY-MM-DD by day' })
  period: string;
}

export class RevenueByTierDto extends AmountCountDto {
  @ApiProperty({ enum: Tier }) tier: Tier;
}

export class RevenueByMethodDto extends AmountCountDto {
  @ApiProperty({ enum: PaymentMethod }) method: PaymentMethod;
}

export class RevenueReportDto {
  @ApiProperty({ example: '2026-06-01' }) from: string;
  @ApiProperty({ example: '2026-11-19' }) to: string;
  @ApiProperty({ enum: ['day', 'month'] }) groupBy: GroupBy;
  @ApiProperty({ example: 'BOB' }) currency: string;
  @ApiProperty({ type: AmountCountDto }) total: AmountCountDto;

  @ApiProperty({ type: [RevenuePeriodDto], description: 'Every period, oldest first' })
  periods: RevenuePeriodDto[];

  @ApiProperty({ type: [RevenueByTierDto], description: 'Every tier' })
  byTier: RevenueByTierDto[];

  @ApiProperty({ type: [RevenueByMethodDto], description: 'Every payment method' })
  byMethod: RevenueByMethodDto[];
}

export class AttendanceDayDto {
  @ApiProperty({ example: '2026-11-19' }) date: string;
  @ApiProperty() count: number;
}

export class AttendanceCellDto {
  @ApiProperty({ minimum: 1, maximum: 7, description: 'ISO weekday: 1 = Monday … 7 = Sunday' })
  weekday: number;

  @ApiProperty({ minimum: 0, maximum: 23, description: 'Hour of day in the gym timezone' })
  hour: number;

  @ApiProperty() count: number;
}

export class AttendanceReportDto {
  @ApiProperty({ example: '2026-10-21' }) from: string;
  @ApiProperty({ example: '2026-11-19' }) to: string;
  @ApiProperty({ description: 'Successful check-ins in the range' }) total: number;

  @ApiProperty({ type: [AttendanceDayDto], description: 'Every day, oldest first' })
  days: AttendanceDayDto[];

  @ApiProperty({
    type: [AttendanceCellDto],
    description: '7 × 24 busy-hours grid, Monday 00:00 first',
  })
  hours: AttendanceCellDto[];
}

export class ExpiringMemberDto {
  @ApiProperty() id: string;
  @ApiProperty() firstName: string;
  @ApiProperty() lastName: string;
  @ApiProperty({ example: '+59171234567' }) phone: string;
  @ApiProperty({ enum: Tier }) tier: Tier;
  @ApiProperty({ example: '2026-11-25' }) endDate: string;
  @ApiProperty() daysLeft: number;

  @ApiProperty({ type: String, nullable: true, example: '2026-11-18T22:05:00.000Z' })
  lastCheckinAt: string | null;
}

export class ExpiringReportDto {
  @ApiProperty() days: number;

  @ApiProperty({ type: [ExpiringMemberDto], description: 'Soonest end date first' })
  items: ExpiringMemberDto[];
}
