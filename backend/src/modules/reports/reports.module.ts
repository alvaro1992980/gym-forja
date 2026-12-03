import { Module } from '@nestjs/common';
import { SettingsModule } from '../settings/settings.module';
import { ReportsController } from './reports.controller';
import { ReportsService } from './reports.service';

/** Reports for the owner (docs/PLAN.md section 8.10, D9). */
@Module({
  imports: [SettingsModule],
  controllers: [ReportsController],
  providers: [ReportsService],
})
export class ReportsModule {}
