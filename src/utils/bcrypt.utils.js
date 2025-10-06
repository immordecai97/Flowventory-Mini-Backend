import bcrypt from 'bcrypt';

/**
 * Hashear una contraseña
 * @param {*} password Contraseña sin hash
 * @returns {Promise<string>} Contraseña hasheada
 */
export const hashPassword = async (password) => {
	const saltRounds = parseInt(process.env.SALT_ROUNDS) || 10;
	return await bcrypt.hash(password, saltRounds);
}

/**
 * Comparar una contraseña sin hash con una contraseña hasheada
 * @param {*} password Contraseña sin hash
 * @param {*} hashedPassword Contraseña hasheada
 * @returns {Promise<boolean>} True si las contraseñas coinciden, false en caso contrario
 */
export const comparePassword = async (password, hashedPassword) => 
	await bcrypt.compare(password, hashedPassword);