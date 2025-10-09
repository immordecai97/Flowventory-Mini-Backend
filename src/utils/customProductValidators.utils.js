export const validateRequiredFields = (data, fieldConfigs) => {
  const errors = [];

  fieldConfigs.forEach(config => {
    const { field, value, name, minLength, minValue } = config;
    
    // Validar campo requerido
    if (value === undefined || value === null || value === '') {
      errors.push(`${name} es obligatorio`);
      return;
    }

    // Validar longitud mínima
    if (minLength && String(value).length < minLength) {
      errors.push(`${name} debe tener al menos ${minLength} caracteres`);
    }

    // Validar valor mínimo
    if (minValue !== undefined && Number(value) < minValue) {
      errors.push(`${name} no puede ser menor que ${minValue}`);
    }
  });

  return { isValid: errors.length === 0, errors };
};

export const getProductFieldConfigs = (data) => [
  {
    field: 'sku',
    value: data.sku,
    name: 'SKU',
    minLength: 3
  },
  {
    field: 'name',
    value: data.name,
    name: 'Nombre',
    minLength: 3
  },
  {
    field: 'quantity',
    value: data.quantity,
    name: 'Cantidad',
    minValue: 0
  },
  {
    field: 'cost',
    value: data.cost,
    name: 'Costo',
    minValue: 0
  },
  {
    field: 'price',
    value: data.price,
    name: 'Precio',
    minValue: 0
  }
];