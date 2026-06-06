# ReciclApp — Infraestructura

Configuración de infraestructura y despliegue del sistema **ReciclApp** mediante **Docker Compose**. Orquesta todos los servicios necesarios para ejecutar la plataforma en producción.

## Servicios

| Servicio | Imagen | Puerto | Descripción |
|----------|--------|--------|-------------|
| `postgres` | `postgis/postgis:17-3.4` | 5432 | Base de datos con soporte geoespacial |
| `mosquitto` | `eclipse-mosquitto:2.0` | 1883 / 9001 | Broker MQTT para comunicación con sensores |
| `backend` | imagen propia | 3000 | API NestJS |
| `frontend` | imagen propia | — | App Angular (servida por Nginx) |
| `nginx` | `nginx:alpine` | 80 / 443 | Proxy inverso con SSL |

## Requisitos

- Docker
- Docker Compose

## Variables de entorno

Crea un archivo `.env` en la raíz:

```env
POSTGRES_DB=reciclapp
POSTGRES_USER=postgres
POSTGRES_PASSWORD=tu_password
CORS_ORIGIN=https://tu-dominio.com
MQTT_BROKER=mqtt://mosquitto:1883
BACKEND_IMAGE=tu-registry/reciclapp-api-aplicacion:latest
FRONTEND_IMAGE=tu-registry/frontend-web:latest
```

## Despliegue

```bash
docker compose up -d
docker compose logs -f
docker compose down
```

## SSL

```bash
chmod +x setup-ssl.sh
./setup-ssl.sh
```

Los certificados deben ubicarse en `./ssl/` para que Nginx los encuentre.

## Base de datos

`init-db.sql` se ejecuta automáticamente al crear el contenedor de PostgreSQL por primera vez.

## Tecnologías

- Docker Compose
- PostgreSQL 17 + PostGIS 3.4
- Eclipse Mosquitto 2.0 (MQTT)
- Nginx (proxy inverso + SSL)
