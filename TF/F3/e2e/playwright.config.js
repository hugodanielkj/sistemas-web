const { defineConfig } = require("@playwright/test");

const port = process.env.PORT || "4000";
const baseURL = process.env.BASE_URL || `http://127.0.0.1:${port}`;

module.exports = defineConfig({
  testDir: "./tests",
  timeout: 30_000,
  expect: {
    timeout: 10_000,
  },
  fullyParallel: false,
  retries: 0,
  reporter: [["list"], ["html", { open: "never" }]],
  use: {
    baseURL,
    headless: true,
    trace: "on-first-retry",
  },
  webServer: process.env.BASE_URL
    ? undefined
    : {
        command: "mix phx.server",
        cwd: "..",
        url: baseURL,
        reuseExistingServer: true,
        timeout: 120_000,
      },
});
