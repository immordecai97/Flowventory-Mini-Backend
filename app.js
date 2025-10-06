import express from 'express';
import cors from 'cors';
import cookieParser from 'cookie-parser';
import { sequelize } from './src/config/database.config.js';
import { routerAPI } from './src/routes/index.routes.js';

const app = express();
const PORT = process.env.PORT || 3000;
const server = () => console.log(`Server is running on http://localhost:${PORT}`);
const initServer = async ()  => {
	try {
		await sequelize.sync();
		app.listen(PORT, server);
	}
	catch (error) {
		console.error('Unable to connect to the database:', error);
	}
};
const corsOptions = {
  origin: 'http://localhost:5173',
  credentials: true,
};

app.use(express.json());
app.use(cors(corsOptions));
app.use(cookieParser());

routerAPI(app);

initServer();