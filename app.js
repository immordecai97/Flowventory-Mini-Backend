import express from 'express';
import cors from 'cors';
import cookieParser from 'cookie-parser';
import morgan from 'morgan';
import { sequelize } from './src/config/database.config.js';
import { routerAPI } from './src/routes/index.routes.js';

const app = express();
const PORT = process.env.PORT || 3000;

const corsOptions = {
  origin: 'http://localhost:5173',
  credentials: true,
};

// Hook para reconexión
sequelize.addHook('afterDisconnect', () => {
  console.log('🔄 Conexión perdida, reconectando...');
});

// Middlewares
app.use(morgan('dev'));
app.use(cors(corsOptions));
app.use(express.json());
app.use(cookieParser());

// Health Check (IMPORTANTE para Neon)
app.get('/health', async (req, res) => {
  try {
    await sequelize.authenticate();
    res.status(200).json({ 
      status: 'OK', 
      database: 'connected',
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    res.status(500).json({ 
      status: 'Error', 
      database: 'disconnected',
      error: error.message 
    });
  }
});

// Rutas principales
routerAPI(app);

// Inicialización del servidor
const initServer = async ()  => {
  try {
    console.log('🔄 Intentando conectar con la base de datos...');
    await sequelize.authenticate();
    console.log('✅ Conexión a BD establecida');

    await sequelize.sync({ force: false });
    console.log('✅ Modelos sincronizados');

    app.listen(PORT, () => console.log(`🚀 Servidor ejecutándose en http://localhost:${PORT}`));
  }
  catch (error) {
    console.error('❌ Error al iniciar el servidor:', error.message);
    console.log('💡 Si es timeout de Neon, espera 30 segundos y reintenta');
    
    setTimeout(() => {
      console.log('🔄 Reintentando conexión...');
      initServer();
    }, 30000);
  }
};

// Manejo de errores globales
process.on('unhandledRejection', (err) => {
  console.error('❌ Error no manejado:', err);
  process.exit(1);
});

process.on('uncaughtException', (err) => {
  console.error('❌ Excepción no capturada:', err);
  process.exit(1);
});

initServer();