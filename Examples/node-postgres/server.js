import { createServer } from "node:http";
import pg from "pg";

const database = new pg.Pool({ connectionString: process.env.DATABASE_URL });
database.on("error", (error) => console.error(`Postgres connection lost: ${error.message}`));
await database.query("CREATE TABLE IF NOT EXISTS visits (at timestamptz DEFAULT now())");

async function countVisit() {
  await database.query("INSERT INTO visits DEFAULT VALUES");
  const { rows } = await database.query("SELECT count(*) FROM visits");
  return rows[0].count;
}

createServer(async (request, response) => {
  if (request.url !== "/") return response.writeHead(404).end();
  try {
    response.end(`Visits saved in Postgres: ${await countVisit()}\n`);
  } catch (error) {
    response.writeHead(500).end(`Postgres did not answer: ${error.message}\n`);
  }
}).listen(3000, "0.0.0.0");
