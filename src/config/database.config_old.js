import { Sequelize } from 'sequelize';

export const sequelize = new Sequelize(
  process.env.PGDATABASE,
  process.env.PGUSER,
  process.env.PGPASSWORD,
  {
    host: process.env.PGHOST,
    port: process.env.PGPORT,
    dialect: 'postgres',
    logging: false,
    
    // 🔥 Configuración OPTIMIZADA para Neon
    pool: {
      max: 5,
      min: 0,
      acquire: 60000,  // Aumentado a 60s para cold starts
      idle: 10000,
    },
    
    retry: {
      max: 10,         // Más intentos para Neon
      timeout: 5000,   // 5 segundos entre intentos
      match: [         // Errores específicos a capturar
        /ConnectionError/,
        /SequelizeConnectionError/,
        /ECONNREFUSED/,
        /ETIMEDOUT/,
        /getaddrinfo ENOTFOUND/,
      ],
    },
    
    // Opciones específicas para PostgreSQL/Neon
    dialectOptions: {
      connectTimeout: 60000,  // 60 segundos para conexión inicial
      ssl: process.env.NODE_ENV === 'production' ? { 
        rejectUnauthorized: false 
      } : false
    }
  }
);

export const testConnection = async () => {
  try {
    await sequelize.authenticate();
    console.log('✅ Conexión a Neon establecida correctamente');
    return true;
  } catch (error) {
    console.error('❌ Error conectando a Neon:', error.message);
    return false;
  }
};