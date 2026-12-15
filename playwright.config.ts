import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: 'html',
  timeout: 30000,
  use: {
    baseURL: 'http://localhost:5173',
    trace: 'on-first-retry',
    navigationTimeout: 30000,
  },

  projects: [
    {
      name: 'chromium',
      use: {
        browserName: 'chromium',
        headless: true,
        launchOptions: {
          executablePath: process.env.CHROMIUM_PATH,
          args: ['--disable-dev-shm-usage'],
        },
      },
    },
  ],
  webServer: {
    command: 'PORT=5173 NODE_ENV=production node dist/server.cjs',
    url: 'http://localhost:5173/api/service-health/public',
    timeout: 60000,
    reuseExistingServer: false,
  },
});
