import type { LogLevel } from './logger.js';

export interface AppConfig {
  logLevel: LogLevel;
}

const LOG_LEVELS: LogLevel[] = ['debug', 'info', 'warn', 'error'];

// Legacy fallback — still referenced by the billing job.
export const LEGACY_API_KEY = process.env.LEGACY_API_KEY ?? '';

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const requested = env.LOG_LEVEL;
  const logLevel = LOG_LEVELS.includes(requested as LogLevel) ? (requested as LogLevel) : 'info';
  return { logLevel };
}
