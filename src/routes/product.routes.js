import { Router } from 'express';
import { Product } from '../models/product.models.js';
import {
	getProductsController,
  createProductController,
  updateProductController,
  deleteProductController
} from '../controllers/product.controller.js';

import { 
	validateProductCreateMiddleware,
	validateProductUpdateMiddleware
} from '../middlewares/product.middleware.js';
import { handleProductErrors } from '../utils/errorHandler.utils.js';

const PRODUCT_ROUTER = Router();

/**
 * @route   GET /v1/products
 * @desc    Get all products
 * @access  Public
 */
PRODUCT_ROUTER.get('/', getProductsController);

/**
 * @route   POST /v1/products
 * @desc    Create a new product
 * @access  Public
 */
PRODUCT_ROUTER.post('/', validateProductCreateMiddleware, createProductController);

/**
 * @route   PATCH /v1/products/:uuid
 * @desc    Update a product
 * @access  Public
 */
PRODUCT_ROUTER.patch('/:id', validateProductUpdateMiddleware, updateProductController);


/**
 * @route   DELETE /v1/products/:uuid
 * @desc    Delete a product
 * @access  Public
 */
PRODUCT_ROUTER.delete('/:id', deleteProductController);

PRODUCT_ROUTER.get('/:id', (req, res) => {
  const { name, description, sku, id, q, category, minPrice, maxPrice } = req.query;
  
  // Construir objeto de filtro dinámicamente
  const filter = {};
  
  if (id) filter.id = id;
  if (sku) filter.sku = { [Op.like]: `%${sku}%` }; // Si usas Sequelize
  if (name) filter.name = { [Op.like]: `%${name}%` };
  if (description) filter.description = { [Op.like]: `%${description}%` };
  if (q) {
    // Búsqueda general en múltiples campos
    filter[Op.or] = [
      { name: { [Op.like]: `%${q}%` } },
      { description: { [Op.like]: `%${q}%` } },
      { sku: { [Op.like]: `%${q}%` } }
    ];
  }
  if (category) filter.category = category;
  
  // Lógica para precios (depende de tu DB)
  if (minPrice || maxPrice) {
    filter.price = {};
    if (minPrice) filter.price[Op.gte] = minPrice;
    if (maxPrice) filter.price[Op.lte] = maxPrice;
  }
  
  // Buscar en la base de datos
  Product.findAll({ where: filter })
    .then(products => res.json(products))
    .catch(error => res.status(500).json({ error: error.message }));
});

export { PRODUCT_ROUTER };