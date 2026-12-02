import { ConnectedSocket, MessageBody, OnGatewayDisconnect, SubscribeMessage, WebSocketGateway } from '@nestjs/websockets';
import type { WebSocket } from 'ws';

@WebSocketGateway({ path: '/ws' })
export class BenchGateway implements OnGatewayDisconnect {
  private readonly bench = new Set<WebSocket>();

  @SubscribeMessage('subscribe')
  subscribe(@ConnectedSocket() client: WebSocket, @MessageBody() topic: unknown): void {
    if (topic === 'bench') this.bench.add(client);
  }

  handleDisconnect(client: WebSocket): void {
    this.bench.delete(client);
  }

  ping(t: number): void {
    const frame = JSON.stringify({ event: 'ping', data: { t } });
    for (const c of this.bench) if (c.readyState === 1) c.send(frame);
  }
}
