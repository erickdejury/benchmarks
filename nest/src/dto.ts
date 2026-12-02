import { IsInt, IsNumber, Max, Min } from 'class-validator';

export class CreateOrderDto {
  @IsInt() @Min(1) part_id: number;
  @IsInt() @Min(1) @Max(10) quantity: number;
}

export class BroadcastDto {
  @IsNumber() t: number;
}
