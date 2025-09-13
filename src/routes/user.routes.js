import { Router } from 'express';
import { Op } from 'sequelize';
import { User } from '../models/user.models.js';


const userRouter = Router();

userRouter.get('/', async (req, res) => {
	try {
		const users = await User.findAll();
		res.json(users);
	} catch (error) {
		res.status(500).json({ 
			error: 'Error al obtener los usuarios',
			perreo: error
		});
	}
});

userRouter.post('/register', async (req, res) => {
	const { username, password } = req.body;
	try {
		const newUser = await User.create({ username, password });
		res.status(201).json({
			user: newUser,
			message: 'Empleado creado exitosamente'
		});
	} catch (error) {
		res.status(500).json({ 
			message: 'Error al crear el usuario',
			error
		});
	}
});

userRouter.post('/register/admin', async (req, res) => {
	const { username, password } = req.body;
	try {
		const newUser = await User.create({ username, password, role: 'admin' });
		res.status(201).json({
			user: newUser,
			message: 'Admin creado exitosamente'
		});
	} catch (error) {
		res.status(500).json({ 
			message: 'Error al crear el usuario',
			error
		});
	}
});

userRouter.post('/register/superadmin', async (req, res) => {
	const { username, password } = req.body;
	try {
		const newUser = await User.create({ username, password, role: 'superadmin' });
		res.status(201).json({
			user: newUser,
			message: 'Superadmin creado exitosamente'
		});
	} catch (error) {
		res.status(500).json({ 
			message: 'Error al crear el usuario',
			error
		});
	}
});



userRouter.post('/login', async (req, res) => {
	const { username, password } = req.body;
	try {
		const user = await User.findOne({
			where: {
				[Op.and]: [
					{ username },
					{ role: 'employee' },
				]
			}
		});
		if (user && user.role === 'employee') {
			res.json({ message: 'Login para empleado exitoso', user });
		} else {
			res.status(401).json({ error: 'Credenciales inválidas' });
		}
	} catch (error) {
		res.status(500).json({ error: 'Error al iniciar sesión' });
	}
});

userRouter.post('/login/admin', async (req, res) => {
	const { username, password } = req.body;
	try {
		const user = await User.findOne({ where: { username, password } });
		if (user && user.role === 'admin') {
			res.json({ message: 'Login para administrador exitoso', user });
		} else {
			res.status(401).json({ error: 'Credenciales inválidas' });
		}
	} catch (error) {
		res.status(500).json({ error: 'Error al iniciar sesión' });
	}
});

userRouter.post('/login/superadmin', async (req, res) => {
	const { username, password } = req.body;
	try {
		const user = await User.findOne({ where: { username, password } });
		if (user && user.role === 'superadmin') {
			res.json({ message: 'Login para superadministrador exitoso', user });
		} else {
			res.status(401).json({ error: 'Credenciales inválidas' });
		}
	} catch (error) {
		res.status(500).json({ error: 'Error al iniciar sesión' });
	}
});

userRouter.post('/logout', (req, res) => {
	res.clearCookie('access_token');
	res.json({ message: 'Logout exitoso' });
});


export { userRouter };