import { Column, Entity, JoinColumn, ManyToOne, PrimaryGeneratedColumn } from 'typeorm';

@Entity('stores')
export class Store {
  @PrimaryGeneratedColumn({ type: 'bigint' }) id: number;
  @Column() name: string;
  @Column() city: string;
  @Column({ name: 'created_at', type: 'timestamptz' }) createdAt: Date;
}

@Entity('parts')
export class Part {
  @PrimaryGeneratedColumn({ type: 'bigint' }) id: number;
  @Column({ name: 'store_id', type: 'bigint' }) storeId: number;
  @ManyToOne(() => Store) @JoinColumn({ name: 'store_id' }) store: Store;
  @Column() name: string;
  @Column() sku: string;
  @Column() brand: string;
  @Column({ name: 'price_cents', type: 'int' }) priceCents: number;
  @Column({ type: 'char', length: 3 }) currency: string;
  @Column({ type: 'int' }) stock: number;
  @Column({ name: 'created_at', type: 'timestamptz' }) createdAt: Date;
  @Column({ name: 'updated_at', type: 'timestamptz' }) updatedAt: Date;
}

@Entity('orders')
export class Order {
  @PrimaryGeneratedColumn({ type: 'bigint' }) id: number;
  @Column({ name: 'user_id', type: 'bigint' }) userId: number;
  @Column({ name: 'part_id', type: 'bigint' }) partId: number;
  @ManyToOne(() => Part) @JoinColumn({ name: 'part_id' }) part: Part;
  @Column({ type: 'int' }) quantity: number;
  @Column({ name: 'total_cents', type: 'int' }) totalCents: number;
  @Column({ type: 'char', length: 3 }) currency: string;
  @Column() status: string;
  @Column({ name: 'created_at', type: 'timestamptz', insert: false, update: false }) createdAt: Date;
}

export const partJson = (p: Part) => ({
  id: p.id, store_id: p.storeId, name: p.name, sku: p.sku, brand: p.brand,
  price_cents: p.priceCents, currency: p.currency, stock: p.stock,
});
