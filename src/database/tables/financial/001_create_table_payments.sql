CREATE TABLE financial.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID REFERENCES sales.orders(id),
    amount DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50) CHECK (payment_method IN (
        'cash', 'card', 'transfer', 'deposit'
    )),
    payment_type VARCHAR(20) CHECK (payment_type IN (
        'deposit', 'installment', 'full'
    )),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);