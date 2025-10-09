import { Router } from 'express';
import { USER_ROUTER } from './user.routes.js';
import { PRODUCT_ROUTER } from './product.routes.js';

const API_ROUTER = Router();
const VERSION = '/v1';

export const routerAPI = (app) => {
	app.use(VERSION, API_ROUTER);
	API_ROUTER.use('/auth', USER_ROUTER);
	API_ROUTER.use('/products', PRODUCT_ROUTER);
	API_ROUTER.use((req, res) => {
    res.status(404).json({ error: 'Endpoint no encontrado' });
  });
};