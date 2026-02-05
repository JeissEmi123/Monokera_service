# Monokera — Microservicios de Pedidos y Clientes (Rails)

Repositorio de la prueba técnica backend: dos microservicios Rails (solo API) y la infraestructura para correrlos en Docker.

`order_service` crea pedidos y emite el evento `order.created.v1`.  
`customer_service` expone clientes precargados (seeds) y consume ese evento para mantener el contador `orders_count`.

## Arranque rápido (Docker)
Requisitos: Docker + Docker Compose.

Levantar todo:
```bash
make up
```

Bajar todo:
```bash
make down
```

Puertos:
- Pedidos: `http://localhost:3000`
- Clientes: `http://localhost:3001`
- Panel de RabbitMQ: `http://localhost:15672` (usuario/clave: `guest`/`guest`)

Nota: al iniciar, los contenedores ejecutan `db:prepare` y el servicio de clientes también corre `db:seed` (IDs `1..10`).

## Endpoints
Pedidos (`order_service`):
- `POST /orders`
- `GET /orders?customer_id=ID`

Clientes (`customer_service`):
- `GET /customers/:id` (retorna `customer_name`, `address`, `orders_count`)

## Prueba rápida (para ver el flujo completo)
1) Consultar un cliente:
```bash
curl http://localhost:3001/customers/1
```

2) Crear un pedido:
```bash
curl -X POST http://localhost:3000/orders \
  -H "Content-Type: application/json" \
  -H "X-Request-Id: demo-trace-1" \
  -d '{"customer_id":1,"product_name":"Mouse","quantity":2,"price":"19.99","currency":"COP","status":"created"}'
```

3) Ver el contador actualizado (puede tardar 1-2 segundos por la publicación/consumo del evento):
```bash
curl http://localhost:3001/customers/1
```

## Crear un pedido (2 formatos)
Para facilitar las pruebas se aceptan dos estilos:

1) JSON plano:
```bash
curl -X POST http://localhost:3000/orders \
  -H "Content-Type: application/json" \
  -H "X-Request-Id: demo-trace-1" \
  -d '{"customer_id":1,"product_name":"Mouse","quantity":2,"price":"19.99","currency":"COP","status":"created"}'
```

2) Wrapper Rails:
```bash
curl -X POST http://localhost:3000/orders \
  -H "Content-Type: application/json" \
  -d '{"order":{"customer_id":1,"product_name":"Mouse","quantity":2,"price":"19.99","currency":"COP","status":"created"}}'
```

`price` se recibe como decimal (string o número) y se persiste como `price_cents` (entero).

## Eventos (RabbitMQ)
Cuando se crea un pedido se genera un evento `order.created.v1`.

RabbitMQ:
- Intercambio (exchange) tipo topic: `orders.topic`
- Clave de enrutamiento (routing key): `order.created.v1`
- Cola (queue): `customer_service.order_created`
- Cola de fallos (DLQ): `customer_service.order_created.dlq`

Cuerpo del mensaje (ejemplo):
```json
{
  "event_id": "uuid",
  "event_type": "order.created.v1",
  "occurred_at": "ISO8601",
  "producer": "order_service",
  "trace_id": "demo-trace-1",
  "data": {
    "order_id": "uuid",
    "customer_id": 1,
    "product_name": "Mouse",
    "quantity": 2,
    "price_cents": 1999,
    "currency": "COP",
    "status": "created"
  }
}
```

En `customer_service` se garantiza idempotencia guardando `event_id` en `processed_events` (si el mensaje llega repetido, no vuelve a incrementar).

Decisión clave: el `order_service` usa Outbox para no depender de RabbitMQ dentro del request. Si RabbitMQ está lento/caído, el pedido queda guardado y el publicador reintenta en segundo plano (consistencia eventual).

## Cómo funciona (resumen)
1. `POST /orders` → `order_service` consulta `GET /customers/:id` en `customer_service`.
2. En una misma transacción se crean `orders` y `outbox_events (pending)`.
3. Sidekiq publica pendientes a RabbitMQ.
4. `customer_service` consume, valida e incrementa `orders_count`.

Diagrama (ASCII):
```text
Cliente
  |
  | POST /orders  (X-Request-Id => trace_id)
  v
order_service -------------- HTTP GET /customers/:id ---------------> customer_service (API)
  |
  | (misma transacción)
  |  - INSERT orders (customer_snapshot)
  |  - INSERT outbox_events (pending)
  v
Postgres (order_service) -> Sidekiq -> RabbitMQ (orders.topic / order.created.v1) -> customer_consumer -> Postgres (customer_service)
```

## Errores
Pedidos:
- `422` `customer_not_found`
- `503` `service_unavailable` (timeout/errores del servicio de clientes)
- `422` `unprocessable_entity` (request inválido)

Clientes:
- `404` `not_found`
- `422` `unprocessable_entity`

## Pruebas
```bash
make test-order
make test-customer
```

## Variables de entorno
Ejemplos:
- `order_service/.env.example`
- `customer_service/.env.example`

## Organización del código
En ambos servicios la lógica vive en `app/hex/` (separación por capas):
- `domain`: reglas (ej. `Domain::Money`)
- `application`: casos de uso (ej. `Application::Orders::CreateOrder`)
- `infrastructure`: adaptadores (HTTP, RabbitMQ)
- `interfaces`: controllers, jobs y consumers
