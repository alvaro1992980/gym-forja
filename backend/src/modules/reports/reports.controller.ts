import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Role } from '@prisma/client';
import { Roles } from '../../common/auth/decorators';
import {
  AttendanceReportDto,
  DashboardDto,
  ExpiringQueryDto,
  ExpiringReportDto,
  ReportRangeQueryDto,
  RevenueQueryDto,
  RevenueReportDto,
} from './dto';
import { ReportsService } from './reports.service';

@ApiTags('admin / reports')
@ApiBearerAuth()
@Roles(Role.ADMIN)
@Controller('admin/reports')
export class ReportsController {
  constructor(private readonly reports: ReportsService) {}

  @Get('dashboard')
  @ApiOperation({ summary: 'Dashboard cards (section 9.3 #1)' })
  @ApiOkResponse({ type: DashboardDto })
  dashboard(): Promise<DashboardDto> {
    return this.reports.dashboard();
  }

  @Get('revenue')
  @ApiOperation({ summary: 'Non-voided payments by period, tier and method' })
  @ApiOkResponse({ type: RevenueReportDto })
  revenue(@Query() q: RevenueQueryDto): Promise<RevenueReportDto> {
    return this.reports.revenue(q);
  }

  @Get('attendance')
  @ApiOperation({ summary: 'Check-ins per day and busy hours (weekday × hour)' })
  @ApiOkResponse({ type: AttendanceReportDto })
  attendance(@Query() q: ReportRangeQueryDto): Promise<AttendanceReportDto> {
    return this.reports.attendance(q);
  }

  @Get('expiring')
  @ApiOperation({ summary: 'Members to call before their membership ends' })
  @ApiOkResponse({ type: ExpiringReportDto })
  expiring(@Query() q: ExpiringQueryDto): Promise<ExpiringReportDto> {
    return this.reports.expiring(q.days);
  }
}
