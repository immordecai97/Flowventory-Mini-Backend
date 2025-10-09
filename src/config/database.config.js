import { Pool } from 'pg';

const { PGHOST, PGDATABASE, PGUSER, PGPASSWORD } = process.env;

export const pool = new Pool({
  // Connection settings
  host: PGHOST,             // it could be an IP address or a domain name
  user: PGUSER,             // username
  database: PGDATABASE,
  password: PGPASSWORD,
  port: 5432,
  // Pool settings
  max: 20,                   // maximum number of clients in the pool
  min: 4,                     // minimum number of clients in the pool
  idleTimeoutMillis: 30000,   // close idle clients after 30 seconds
  connectionTimeoutMillis: 2000, // return an error after 2 seconds if connection could not be established
});

// Error handling
pool.on('error', (err, client) => {
  console.error('Unexpected error on idle client', err);
  process.exit(-1);
});

// Test the connection
export const testConnection = async () => {
  try {
    const client = await pool.connect();
    console.log('✅ Conectado a PostgreSQL correctamente');
    client.release();
  } catch (error) {
    console.error('❌ Error conectando a PostgreSQL:', error);
    process.exit(1);
  }
};