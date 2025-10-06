import { verifyToken } from "../utils/jwt.utils.js";

export const isAuthenticatedMiddleware = (req, res, next) => {
	const token = req.cookies['access_token'];
	if (!token) return res.status(401).json({ 
		authenticated: false, 
		message: 'No autenticado'
	});
	try {
		const decoded = verifyToken(token);
		console.log('Token decodificado', decoded);
		if (!decoded) return res.status(401).json({ 
			authenticated: false, 
			message: 'Token inválido' 
		});
		req.user = decoded; // Agrega los datos del usuario decodificado a la solicitud
		next();
	}
	catch (error) {
		return res.status(401).json({ message: 'Token inválido', error });
	}
};