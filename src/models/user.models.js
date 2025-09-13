import { sequelize } from '../config/database.config.js';
import { DataTypes, Model } from 'sequelize';
import bcrypt from 'bcrypt';

export class User extends Model {};

const setPasswordHash = async (user) => {
	if (!user.password) return;
	// Hash the password before updating it in the database
	const saltRounds = parseInt(process.env.SALT_ROUNDS) || 10;
	const hashedPassword = await bcrypt.hash(user.password, saltRounds);
	user.password = hashedPassword;
};

User.init({
	id: {
		type: DataTypes.UUID,
		defaultValue: DataTypes.UUIDV4,
		primaryKey: true,
		allowNull: false,
	},
	username: {
		type: DataTypes.STRING,
		allowNull: false,
		unique: true,
	},
	// email: {
	// 	type: DataTypes.STRING,
	// 	allowNull: true,       // ← Puede ser NULL
	// 	unique: true,
	// 	validate: {
	// 		isEmail: true
	// 	}
	// },
	password: {
		type: DataTypes.STRING,
		allowNull: false,
	},
	role: {
		type: DataTypes.ENUM('superadmin', 'admin', 'employee'),
		defaultValue: 'employee',
		allowNull: false
	}
},
	{ 
		sequelize,
		modelName: 'User',
		timestamps: true,
		hooks: {
			beforeCreate: setPasswordHash,
			beforeUpdate: setPasswordHash
		}
	}
);