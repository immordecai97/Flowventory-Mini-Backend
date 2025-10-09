import { Product } from '../models/product.models.js';
import { Op } from 'sequelize';


export const getProductsController = async (req, res) => {
	try {
		const productList = await Product.findAll();
		res.status(200).json({ productList });
	}
	catch (error) {
		res.status(500).json({ 
			message: 'Hubo un error al obtener los productos',
			error
		});
	}
};

export const createProductController = async (req, res) => {
  try {
    const { sku, name, description, quantity, cost, price } = req.body;

    const newProduct = await Product.create({
      sku,
      name,
      description: description || null,
      quantity,
      cost,
      price
    });
    
    res.status(201).json({ 
      message: 'Producto creado exitosamente', 
      product: newProduct 
    });
  }
  catch (error) {
    handleProductErrors(error, res);
  }
};

export const updateProductController = async (req, res) => {
  try {
    const { id } = req.params;
    const updateData = req.body;

    const product = await Product.findByPk(id);
    if (!product) {
      return res.status(404).json({ message: 'Producto no encontrado' });
    }

    await product.update(updateData);
    
    res.json({ 
      message: 'Producto actualizado exitosamente', 
      product 
    });
  }
  catch (error) {
    handleProductErrors(error, res);
  }
};

export const deleteProductController = async (req, res) => {
  try {
    const { id } = req.params;

    const product = await Product.findByPk(id);
    if (!product) return res.status(404).json({ message: 'Producto no encontrado' });
    await product.destroy();
    res.status(200).json({ message: 'Producto eliminado exitosamente' });
  }
  catch (error) {
    handleProductErrors(error, res);
  }
};