import { validateRequiredFields, getProductFieldConfigs } from '../utils/customProductValidators.utils.js';

export const validateProductMiddleware = (options = {}) => {
  return (req, res, next) => {
    const { isUpdate = false } = options;
    const fieldConfigs = getProductFieldConfigs(req.body);
    const validation = validateRequiredFields(req.body, fieldConfigs, isUpdate);
    
    if (!validation.isValid) {
      const message = isUpdate 
        ? 'Errores de validación en la actualización' 
        : 'Errores de validación en el producto';
      
      return res.status(400).json({
        message,
        errors: validation.errors
      });
    }
    
    next();
  };
};

// O exportamos directamente los middlewares preconfigurados
export const validateProductCreateMiddleware = validateProductMiddleware({ isUpdate: false });
export const validateProductUpdateMiddleware = validateProductMiddleware({ isUpdate: true });