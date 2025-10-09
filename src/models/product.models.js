import { sequelize } from '../config/database.config.js';
import { DataTypes, Model } from 'sequelize';

export class Product extends Model {};

Product.init({
	id: {
		type: DataTypes.UUID,
		defaultValue: DataTypes.UUIDV4,
		primaryKey: true,
		allowNull: false,
	},
	sku: {
		type: DataTypes.STRING,
		allowNull: false,
		unique: true,
		validate: {
			min: 0,
		}
	},
	name: {
		type: DataTypes.STRING,
		allowNull: false,
		unique: true,
		validate: {
			min: 3
		}
	},
	description: {
    type: DataTypes.TEXT,
    allowNull: true
  },
	quantity: {
		type: DataTypes.INTEGER,
		allowNull: false,
		defaultValue: 0,
		validate: {
			min: 0
		}
	},
	cost: {
		type: DataTypes.DECIMAL(10,2),
		defaultValue: 0,
		allowNull: false,
		validate: {
			min: 0
		}
	},
	price: {
		type: DataTypes.DECIMAL(10,2),
		defaultValue: 0,
		allowNull: false,
		validate: {
			min: 0
		}
	}
},
	{ 
		sequelize,
		modelName: 'Product',
		timestamps: true,
	}
);