const assert = require("node:assert/strict");
const { once } = require("node:events");
const test = require("node:test");
const { createAppServer } = require("../dist/server.js");

async function withServer(options, run) {
  const server = createAppServer(options);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");

  const address = server.address();
  assert.notEqual(address, null);
  assert.notEqual(typeof address, "string");

  try {
    await run(`http://127.0.0.1:${address.port}`);
  } finally {
    server.close();
    await once(server, "close");
  }
}

test("the home endpoint identifies the release", async () => {
  await withServer({ version: "v2" }, async (baseUrl) => {
    const response = await fetch(baseUrl);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), {
      service: "dockerfile-optimization-demo",
      version: "v2",
      message: "Hello from release v2",
    });
  });
});

test("the health endpoint reports failures for rollback exercises", async () => {
  await withServer({ version: "broken", failHealthcheck: true }, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/health`);
    assert.equal(response.status, 503);
    assert.deepEqual(await response.json(), {
      healthy: false,
      version: "broken",
    });
  });
});

test("unknown routes return 404", async () => {
  await withServer({}, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/missing`);
    assert.equal(response.status, 404);
  });
});
