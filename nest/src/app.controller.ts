import {
  Body, ConflictException, Controller, Get, HttpCode, NotFoundException, Param, Post, Query, Req, UseGuards,
} from '@nestjs/common';
import { InjectDataSource, InjectRepository } from '@nestjs/typeorm';
import { DataSource, Repository } from 'typeorm';
import { JwtAuthGuard } from './auth.guard';
import { BenchGateway } from './bench.gateway';
import { BroadcastDto, CreateOrderDto } from './dto';
import { Order, Part, partJson } from './entities';

const notFound = () => new NotFoundException({ error: 'not_found' });
const posInt = (v: unknown, dflt: number) => {
  const n = Number.parseInt(String(v ?? ''), 10);
  return Number.isFinite(n) && n >= 1 ? n : dflt;
};

@Controller()
export class AppController {
  constructor(
    @InjectRepository(Part) private readonly parts: Repository<Part>,
    @InjectRepository(Order) private readonly orders: Repository<Order>,
    @InjectDataSource() private readonly ds: DataSource,
    private readonly gateway: BenchGateway,
  ) {}

  @Get('health')
  health() {
    return { status: 'ok' };
  }

  @Get('parts/:id')
  async part(@Param('id') idRaw: string) {
    const id = Number(idRaw);
    if (!Number.isSafeInteger(id) || id < 1) throw notFound();
    const p = await this.parts.findOneBy({ id });
    if (!p) throw notFound();
    return partJson(p);
  }

  @Get('parts')
  async list(@Query('brand') brand: string, @Query('page') pageRaw?: string) {
    const page = posInt(pageRaw, 1);
    const rows = await this.parts
      .createQueryBuilder('p')
      .innerJoinAndSelect('p.store', 's')
      .where('p.brand = :brand', { brand: String(brand ?? '') })
      .orderBy('p.id', 'DESC')
      .limit(20)
      .offset((page - 1) * 20)
      .getMany();
    return {
      page,
      data: rows.map((p) => ({ ...partJson(p), store: { id: p.store.id, name: p.store.name, city: p.store.city } })),
    };
  }

  @Get('queries')
  async queries(@Query('n') nRaw?: string) {
    const n = Math.min(50, posInt(nRaw, 1));
    const rows: (Part | null)[] = [];
    for (let i = 0; i < n; i++) {
      rows.push(await this.parts.findOneBy({ id: 1 + Math.floor(Math.random() * 100000) }));
    }
    return rows.filter((p): p is Part => p !== null).map(partJson);
  }

  @Post('orders')
  @UseGuards(JwtAuthGuard)
  async createOrder(@Req() req: { userId: number }, @Body() dto: CreateOrderDto) {
    const order = await this.ds.transaction(async (m) => {
      const part = await m.findOne(Part, { where: { id: dto.part_id }, lock: { mode: 'pessimistic_write' } });
      if (!part) throw notFound();
      if (part.stock < dto.quantity) throw new ConflictException({ error: 'insufficient_stock' });
      await m.update(Part, { id: part.id }, { stock: part.stock - dto.quantity, updatedAt: new Date() });
      return m.save(
        m.create(Order, {
          userId: req.userId, partId: part.id, quantity: dto.quantity,
          totalCents: part.priceCents * dto.quantity, currency: part.currency, status: 'placed',
        }),
      );
    });
    return {
      id: order.id, user_id: order.userId, part_id: order.partId, quantity: order.quantity,
      total_cents: order.totalCents, currency: order.currency, status: order.status,
    };
  }

  @Get('me/orders')
  @UseGuards(JwtAuthGuard)
  async myOrders(@Req() req: { userId: number }) {
    const rows = await this.orders
      .createQueryBuilder('o')
      .innerJoin('o.part', 'p')
      .addSelect(['p.id', 'p.name'])
      .where('o.user_id = :uid', { uid: req.userId })
      .orderBy('o.id', 'DESC')
      .limit(20)
      .getMany();
    return {
      data: rows.map((o) => ({
        id: o.id, part_id: o.partId, part_name: o.part.name, quantity: o.quantity,
        total_cents: o.totalCents, currency: o.currency, status: o.status,
      })),
    };
  }

  @Post('broadcast')
  @HttpCode(202)
  broadcast(@Body() dto: BroadcastDto) {
    this.gateway.ping(dto.t);
    return { status: 'accepted' };
  }
}
