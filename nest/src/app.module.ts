import { Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AppController } from './app.controller';
import { JwtAuthGuard } from './auth.guard';
import { BenchGateway } from './bench.gateway';
import { Order, Part, Store } from './entities';

const workers = Math.max(1, Number(process.env.WORKERS ?? 2));
const poolSize = Math.max(1, Math.floor(Number(process.env.POOL_SIZE ?? 10) / workers));

@Module({
  imports: [
    TypeOrmModule.forRoot({
      type: 'postgres',
      url: process.env.DATABASE_URL,
      entities: [Store, Part, Order],
      synchronize: false,
      migrationsRun: false,
      parseInt8: true,
      poolSize,
      logging: ['error'],
    }),
    TypeOrmModule.forFeature([Part, Order]),
    JwtModule.register({ secret: process.env.JWT_SECRET, verifyOptions: { algorithms: ['HS256'] } }),
  ],
  controllers: [AppController],
  providers: [BenchGateway, JwtAuthGuard],
})
export class AppModule {}
