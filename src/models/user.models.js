import { sequelize } from '../config/database.config.js';
import { DataTypes, Model } from 'sequelize';
import { hashPassword } from '../utils/bcrypt.utils.js';

const setPasswordHash = async (user) => {
	const hashedPassword = await hashPassword(user.password);
	user.password = hashedPassword;
};

export class User extends Model {};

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
	// 	allowNull: true,       // <- Puede ser NULL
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