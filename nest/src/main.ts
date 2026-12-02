import 'reflect-metadata';
import cluster from 'node:cluster';
import { UnprocessableEntityException, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { WsAdapter } from '@nestjs/platform-ws';
import { AppModule } from './app.module';

const workers = Math.max(1, Number(process.env.WORKERS ?? 2));

async function worker() {
  const app = await NestFactory.create(AppModule, { logger: ['error', 'warn'] });
  app.useWebSocketAdapter(new WsAdapter(app));
  app.useGlobalPipes(
    new ValidationPipe({
      transform: true,
      exceptionFactory: (errors) =>
        new UnprocessableEntityException({
          error: 'invalid',
          fields: Object.fromEntries(errors.map((e) => [e.property, Object.values(e.constraints ?? {})])),
        }),
    }),
  );
  await app.listen(Number(process.env.PORT ?? 8080), '0.0.0.0');
}

if (cluster.isPrimary) {
  for (let i = 0; i < workers; i++) cluster.fork();
  cluster.on('exit', (w, code, signal) => {
    console.warn(`worker ${w.process.pid} exited (${signal ?? code}), restarting`);
    cluster.fork();
  });
  const stop = () => {
    cluster.removeAllListeners('exit');
    for (const w of Object.values(cluster.workers ?? {})) w?.process.kill('SIGTERM');
    process.exit(0);
  };
  process.on('SIGTERM', stop);
  process.on('SIGINT', stop);
} else {
  worker().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}
