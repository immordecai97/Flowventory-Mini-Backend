import { Router } from 'express';
import { userRouter } from './user.routes.js';

const apiRouter = Router();
const version = '/v1';

export const routerAPI = (app) => {
	app.use(version, apiRouter);
	apiRouter.use('/auth', userRouter);
	apiRouter.use((req, res) => {
    res.status(404).json({ error: 'Endpoint no encontrado' });
  });
};