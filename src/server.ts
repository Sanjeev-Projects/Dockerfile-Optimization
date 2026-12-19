import { createServer, type Server } from "node:http";

type AppOptions = {
  version?: string;
  failHealthcheck?: boolean;
};

export function createAppServer(options: AppOptions = {}): Server {
  const version = options.version ?? process.env.APP_VERSION ?? "dev";
  const failHealthcheck =
    options.failHealthcheck ?? process.env.FAIL_HEALTHCHECK === "true";

  return createServer((request, response) => {
    if (request.url === "/health") {
      response.writeHead(failHealthcheck ? 503 : 200, {
        "content-type": "application/json",
      });
      response.end(JSON.stringify({ healthy: !failHealthcheck, version }));
      return;
    }

    if (request.url === "/") {
      response.writeHead(200, { "content-type": "application/json" });
      response.end(
        JSON.stringify({
          service: "dockerfile-optimization-demo",
          version,
          message: `Hello from release ${version}`,
        }),
      );
      return;
    }

    response.writeHead(404, { "content-type": "application/json" });
    response.end(JSON.stringify({ error: "not_found" }));
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT ?? "3000");
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error("PORT must be an integer between 1 and 65535.");
  }

  const server = createAppServer();
  server.listen(port, "0.0.0.0", () => {
    console.log(`HTTP service listening on port ${port}`);
  });

  process.on("SIGTERM", () => {
    server.close(() => process.exit(0));
  });
}
