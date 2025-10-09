export const handleProductErrors = (error, res) => {
  if (error.name === 'SequelizeValidationError') {
    const validationErrors = error.errors.map(err => ({
      field: err.path,
      message: err.message
    }));
    
    return res.status(400).json({
      message: 'Errores de validación de base de datos',
      errors: validationErrors
    });
  }
  
  if (error.name === 'SequelizeUniqueConstraintError') {
    return res.status(400).json({
      message: 'Error de duplicado',
      details: 'El SKU o Nombre ya existe en el sistema'
    });
  }
  
  res.status(500).json({ 
    message: 'Error interno del servidor',
    error: process.env.NODE_ENV === 'development' ? error.message : undefined
  });
};