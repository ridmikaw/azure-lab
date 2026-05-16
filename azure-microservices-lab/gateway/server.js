const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());

// Health check endpoint (required by lab Task 6)
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', service: 'gateway', timestamp: new Date().toISOString() });
});

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'Gateway Service is running',
    version: 'v1',
    endpoints: ['/health', '/items', '/orders', '/payments']
  });
});

// --- Route: Items ---
let items = [
  { id: 1, name: 'Book', price: 12.99 },
  { id: 2, name: 'Laptop', price: 999.99 },
  { id: 3, name: 'Phone', price: 699.99 }
];
let itemCounter = 4;

app.get('/items', (req, res) => res.json(items));
app.post('/items', (req, res) => {
  const item = { id: itemCounter++, ...req.body };
  items.push(item);
  res.status(201).json(item);
});
app.get('/items/:id', (req, res) => {
  const item = items.find(i => i.id === parseInt(req.params.id));
  item ? res.json(item) : res.status(404).json({ error: 'Item not found' });
});

// --- Route: Orders ---
let orders = [];
let orderCounter = 1;

app.get('/orders', (req, res) => res.json(orders));
app.post('/orders', (req, res) => {
  const order = { id: orderCounter++, status: 'PENDING', ...req.body };
  orders.push(order);
  res.status(201).json(order);
});
app.get('/orders/:id', (req, res) => {
  const order = orders.find(o => o.id === parseInt(req.params.id));
  order ? res.json(order) : res.status(404).json({ error: 'Order not found' });
});

// --- Route: Payments ---
let payments = [];
let paymentCounter = 1;

app.get('/payments', (req, res) => res.json(payments));
app.post('/payments/process', (req, res) => {
  const payment = { id: paymentCounter++, status: 'SUCCESS', ...req.body };
  payments.push(payment);
  res.status(201).json(payment);
});
app.get('/payments/:id', (req, res) => {
  const payment = payments.find(p => p.id === parseInt(req.params.id));
  payment ? res.json(payment) : res.status(404).json({ error: 'Payment not found' });
});

app.listen(PORT, () => {
  console.log(`Gateway service running on port ${PORT}`);
});
