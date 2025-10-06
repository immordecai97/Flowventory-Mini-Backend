import { User } from '../models/user.models.js';
import { Op } from 'sequelize';
import { generateToken, verifyToken } from '../utils/jwt.utils.js';
import { comparePassword } from '../utils/bcrypt.utils.js';

/**
CSRF = Cross-Site Request Forgery = Falsificación de solicitud en sitios cruzados
Un ataque donde un sitio web malicioso engaña a tu navegador para que realice acciones no deseadas
en otro sitio donde ya estás autenticado.

Ejemplo rápido:
🏦 Estás logeado en tu banco
🎣 Abres un email con un link malicioso
⚡️ Esa página invisiblemente envía una solicitud a tu banco
💸 Transfiere dinero sin tu consentimiento

Cómo se previene:
Cookies con SameSite attribute
Tokens CSRF (tokens únicos en formularios)
Verificación de origen de la solicitud

En resumen: CSRF aprovecha que tu navegador envía cookies automáticamente a sitios donde estás autenticado.

Tienes varias opciones para mitigar CSRF:

1. Configurar las cookies con el atributo SameSite:
	- `SameSite=Strict`: La cookie solo se envía en solicitudes del mismo sitio.
	- `SameSite=Lax`: La cookie se envía en solicitudes de navegación de nivel superior (GET).
	- `SameSite=None; Secure`: La cookie se envía en todas las solicitudes, pero solo sobre HTTPS.

2. Usar tokens CSRF:
	- Genera un token único para cada sesión de usuario.
	- Incluye este token en formularios y solicitudes AJAX.
	- Verifica el token en el servidor para asegurarte de que coincide.

3. Verificar el origen de la solicitud:
	- Revisa los encabezados `Origin` y `Referer` para asegurarte de que la solicitud proviene de un origen confiable.
4. Autenticación basada en tokens:
	- Usa tokens JWT o similares en lugar de cookies para autenticar solicitudes.
	- Los tokens no se envían automáticamente con cada solicitud, reduciendo el riesgo de CSRF.
5. Implementar medidas adicionales:
	- Limitar los métodos HTTP permitidos (por ejemplo, solo permitir GET y POST).
	- Usar CAPTCHAs para acciones sensibles.
	- Mantener el software y las bibliotecas actualizadas para protegerse contra vulnerabilidades conocidas.


	explicación:
	lax ->	- ✅ Se envía: Cuando haces clic en un enlace normal (navegación GET)
					- ❌ No se envía: En solicitudes embebidas (iframe) o POST desde otros sitios
	strict -> - ✅ Se envía: Solo en solicitudes del mismo sitio
						- ❌ No se envía: En cualquier solicitud desde otro sitio, incluso si haces clic en un enlace
	none -> - ✅ Se envía: En todas las solicitudes, pero solo si la cookie es segura (Secure)
					- ❌ No se envía: Si la cookie no es segura (Secure) o en conexiones no HTTPS
 */
const cookieOptions = {
	httpOnly: true,     // ⛔️ La cookie NO es accesible desde JavaScript (protección contra XSS)
	secure: false,      // 🔓 La cookie se envía sobre HTTP y HTTPS (cambia a true en producción)
	sameSite: 'lax'     // 🛡️ Controla el envío en requests entre sitios (protección CSRF básica)
};

/**
 * Controlador para obtener todos los usuarios.
 * @param {Object} req - Objeto de solicitud de Express.
 * @param {Object} res - Objeto de respuesta de Express.
 * @response {Array} - Lista de usuarios en formato JSON.
 * @response {Object} - Mensaje de error en caso de fallo.
 */
export const getUsersController =	async (req, res) => {
	try {
		const users = await User.findAll({ attributes: { exclude: ['password'] }});
		res.json(users);
	} catch (error) {
		res.status(500).json({ 
			error: 'Error al obtener los usuarios',
			perreo: error
		});
	}
};


/**
 * Controlador para registrar un nuevo usuario.
 * @param {string} role - Rol del usuario a registrar (por defecto "employee").
 * @returns {Function} - Función middleware de Express.
 * @response {Object} - Usuario creado y mensaje de éxito en formato JSON.
 * @response {Object} - Mensaje de error en caso de fallo.
 */
export const registerController = (role = "employee") => async (req, res) => {
	const { username, password } = req.body;
	try {
		if(!username) return res.status(400).json({ message: 'Username es requerido' });
		const newUser = await User.create({ username, password, role });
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
};


/**
 * Controlador para iniciar sesión de un usuario.
 * @param {string} role - Rol del usuario que intenta iniciar sesión (por defecto "employee").
 * @returns {Function} - Función middleware de Express.
 * @response {Object} - Información del usuario y mensaje de éxito en formato JSON.
 * @response {Object} - Mensaje de error en caso de fallo.
 */
export const loginController = (role = "employee") => async (req, res) => {
	const { username, password } = req.body;
	try {
		if (!username) return res.status(400).json({ error: 'Username es requerido' });
		const user = await User.findOne({
			where: {
				[Op.and]: [
					{ username },
					{ role },
				]
			}
		});
		console.log(user);
		if(!user) return res.status(401).json({ error: 'Credenciales inválidas' });
		const isPasswordValid = await comparePassword(password, user.password);
		if (!isPasswordValid) return res.status(401).json({ error: 'Credenciales inválidas' });
		const token = generateToken({ id: user.id, role: user.role });
		res.cookie('access_token', token, cookieOptions);
		res.json({ 
			message: 'Login exitoso',
			user: {
				// id: user.id, //! no sé si lo necesito enviar al frontend
				username: user.username,
				role: user.role 
			}	
		});
	} catch (error) {
		res.status(500).json({ 
			message: error.message || 'Error al iniciar sesión',
			error: { ...error }
		});
	}
};

/**
 * Controlador para cerrar sesión de un usuario.
 * @param {Object} req - Objeto de solicitud de Express.
 * @param {Object} res - Objeto de respuesta de Express.
 * @response {Object} - Mensaje de éxito en formato JSON.
 * @response {Object} - Mensaje de error en caso de fallo.
 */
export const logoutController = (req, res) => {
	res.clearCookie('access_token');
	res.json({ message: 'Logout exitoso' });
}

/**
 * Controlador para eliminar un usuario por ID.
 * @param {Object} req - Objeto de solicitud de Express.
 * @param {Object} res - Objeto de respuesta de Express.
 * @response {Object} - Mensaje de éxito en formato JSON.
 * @response {Object} - Mensaje de error en caso de fallo.
 */
export const deleteUserController = async (req, res) => {
	const { id } = req.params;
	try {
		const deletedCount = await User.destroy({ where: { id } });
		if (deletedCount === 0) return res.status(404).json({ message: 'Usuario no encontrado' });
		res.json({ message: 'Usuario eliminado exitosamente' });
	}
	catch (error) {
		res.status(500).json({
			message: 'Error al eliminar el usuario',
			error
		});
	}
}

/**
 * Controlador para verificar el estado de autenticación del usuario.
 * @param {Object} req - Objeto de solicitud de Express.
 * @param {Object} res - Objeto de respuesta de Express.
 * @response {Object} - Estado de autenticación y datos del usuario en formato JSON.
 * @response {Object} - Mensaje de error en caso de fallo.
 */
export const authStatusController = async (req, res) => {
	try {
		const token = req.cookies['access_token'];
		if (!token) return res.status(401).json({ 
			authenticated: false, 
			message: 'No autenticado'
		});
		const decoded = verifyToken(token);
		if (!decoded) return res.status(401).json({ 
			authenticated: false, 
			message: 'Token inválido'
		});

		const user = await User.findByPk(decoded.id, { 
			attributes: { exclude: ['password'] }
		});

		res.json({
      authenticated: true,
      user: {
        id: user.id,
        email: user.email,
        name: user.name
      }
    });
	}
	catch (error) {
		res.status(500).json({
			authenticated: false,
			message: 'Error al verificar el estado de autenticación',
			error
		});
	}
};

//! IMPORTANTE VER TEMA DE ROLES Y AUTORIZACIÓN
//! -> https://chat.deepseek.com/a/chat/s/62d391ef-336f-43ed-a0fc-d54dc4e65925