import { testConnection } from './database.config.js';

async function main() {
  console.log('🔌 Probando conexión a Neon...');
	try {
		const isConnected = await testConnection();
		if (isConnected) {
			console.log('✅ ¡Conexión exitosa!');
			process.exit(0);
		} else {
			throw new Error('❌ Falló la conexión');
			process.exit(1);
		}
	} catch (error) {
		console.log(error.message);
	}
}

main();