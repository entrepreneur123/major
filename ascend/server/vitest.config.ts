import path from "node:path";
import { cloudflareTest, readD1Migrations } from "@cloudflare/vitest-plugin";
import { defineConfig } from "vitest/config";

// The tests run inside workerd, the runtime of Cloudflare Workers itself, on a database of their own in memory.
export default defineConfig({
	plugins: [
		cloudflareTest(async () => ({
			wrangler: { configPath: "./wrangler.jsonc" },
			// (LANDS: every test of the ranking has a land of its own)
			miniflare: { bindings: { LANDS: "8", TEST_MIGRATIONS: await readD1Migrations(path.join(import.meta.dirname, "migrations")) } },
		})),
	],
	test: { setupFiles: ["./test/setup.ts"], testTimeout: 20000 },
});
