import assert from "node:assert/strict";
import { access, readFile } from "node:fs/promises";
import test from "node:test";

const templateRoot = new URL("../", import.meta.url);

async function render() {
  const workerUrl = new URL("../dist/server/index.js", import.meta.url);
  workerUrl.searchParams.set("test", `${process.pid}-${Date.now()}`);
  const { default: worker } = await import(workerUrl.href);

  return worker.fetch(
    new Request("http://localhost/", {
      headers: {
        accept: "text/html",
        host: "localhost",
      },
    }),
    {
      ASSETS: {
        fetch: async () => new Response("Not found", { status: 404 }),
      },
    },
    {
      waitUntil() {},
      passThroughOnException() {},
    },
  );
}

test("server-renders the finished game shell", async () => {
  const response = await render();
  assert.equal(response.status, 200);
  assert.match(response.headers.get("content-type") ?? "", /^text\/html\b/i);

  const html = await response.text();
  assert.match(html, /<title>鏢袋啦！五關荒野巡迴<\/title>/);
  assert.match(html, /單機五關・本機存檔/);
  assert.match(html, /袋鼠、袋熊、矮袋鼠/);
  assert.match(html, /首次載入後可離線/);
  assert.match(html, /data-testid="game-shell"/);
  assert.match(html, /data-testid="level-grid"/);
  for (let level = 1; level <= 5; level += 1) {
    assert.match(html, new RegExp(`data-testid="level-${level}"`));
  }
  assert.doesNotMatch(html, /codex-preview|development preview/i);
  assert.doesNotMatch(html, /react-loading-skeleton/);
});

test("removes the disposable starter and ships game-specific metadata", async () => {
  const [page, layout, packageJson] = await Promise.all([
    readFile(new URL("../app/page.tsx", import.meta.url), "utf8"),
    readFile(new URL("../app/layout.tsx", import.meta.url), "utf8"),
    readFile(new URL("../package.json", import.meta.url), "utf8"),
  ]);

  assert.match(page, /<BoomerangGameV2 \/>/);
  assert.match(layout, /lang="zh-Hant-TW"/);
  assert.match(layout, /\/og\.png/);
  assert.doesNotMatch(page, /_sites-preview|SkeletonPreview/);
  assert.doesNotMatch(packageJson, /react-loading-skeleton/);

  await assert.rejects(access(new URL("../app/_sites-preview", templateRoot)));
});
