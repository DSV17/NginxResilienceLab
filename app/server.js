// server.js - API mínima com /health e /data

const express = require('express');
const Redis = require('ioredis');

const app = express();
const port = process.env.PORT || 3000;

const redis = new Redis({
  host: process.env.REDIS_HOST || 'redis',
  port: 6379,
  lazyConnect: true,
  retryStrategy: () => null, // Não reconectar automaticamente para falhar rápido
});

let redisReady = false;

redis.on('ready', () => { redisReady = true; });
redis.on('error', () => { redisReady = false; });
redis.on('close', () => { redisReady = false; });

redis.connect().catch(() => {});

app.get('/health', async (req, res) => {
  try {
    await redis.ping();
    res.status(200).json({ status: 'ok', redis: 'connected' });
  } catch (err) {
    res.status(503).json({ status: 'degraded', redis: 'unavailable' });
  }
});

app.get('/data', async (req, res) => {
  try {
    const count = await redis.incr('hits');
    res.json({ message: 'Hello from API', hits: count });
  } catch (err) {
    res.status(503).json({ error: 'Redis unavailable' });
  }
});

app.listen(port, () => {
  console.log(`API listening on port ${port}`);
});
