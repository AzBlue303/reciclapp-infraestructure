#!/bin/bash

# Script de configuración inicial para el VPS
# Ejecutar como root: sudo bash setup.sh

set -e

echo "🚀 Configurando VPS para despliegue..."

# Actualizar sistema
apt update && apt upgrade -y

# Instalar dependencias
apt install -y curl git ufw

# Instalar Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
systemctl start docker
systemctl enable docker

# Instalar Docker Compose
curl -L "https://github.com/docker/compose/releases/download/v2.21.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Crear directorio de aplicación
mkdir -p /opt/app
cd /opt/app

# Configurar firewall
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# Crear directorios necesarios
mkdir -p nginx ssl init-db

# Crear archivo de variables de entorno
cat > .env << 'EOF'
# Database
POSTGRES_DB=myapp
POSTGRES_USER=postgres
POSTGRES_PASSWORD=your_secure_password_here

# Registry images
BACKEND_IMAGE=registry.gitlab.com/tu-usuario/backend-repo:latest
FRONTEND_IMAGE=registry.gitlab.com/tu-usuario/frontend-repo:latest

# VPS IP
VPS_IP=YOUR_VPS_IP_HERE
EOF

# Crear script de inicialización de BD con PostGIS
cat > init-db/01-init.sql << 'EOF'
-- Crear extensión PostGIS (ya incluida en la imagen postgis/postgis)
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;

# Crear script de backup automático
cat > backup.sh << 'EOF'
#!/bin/bash
# Backup de base de datos
BACKUP_DIR="/opt/backups"
mkdir -p $BACKUP_DIR
DATE=$(date +%Y%m%d_%H%M%S)
docker exec postgres_db pg_dump -U postgres myapp > $BACKUP_DIR/backup_$DATE.sql
# Mantener solo últimos 7 backups
find $BACKUP_DIR -name "backup_*.sql" -mtime +7 -delete
EOF

chmod +x backup.sh

# Configurar cron para backups
(crontab -l 2>/dev/null; echo "0 2 * * * /opt/app/backup.sh") | crontab -

# Crear script de renovación SSL
cat > generate-ssl.sh << 'EOF'
#!/bin/bash

# Obtener IP del VPS
VPS_IP=$(hostname -I | awk '{print $1}')

# Crear certificado autofirmado
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout ssl/server.key \
  -out ssl/server.crt \
  -subj "/C=CL/ST=Santiago/L=Santiago/O=MyApp/CN=$VPS_IP" \
  -addext "subjectAltName=IP:$VPS_IP"

echo "Certificado SSL autofirmado creado para IP: $VPS_IP"
EOF

chmod +x generate-ssl.sh

# Generar certificados SSL iniciales
./generate-ssl.sh

echo "✅ Configuración inicial completa!"
echo ""
echo "📋 Próximos pasos:"
echo "1. Editar /opt/app/.env con tus valores reales"
echo "2. Copiar docker-compose.yml a /opt/app/"
echo "3. Copiar nginx.conf a /opt/app/nginx/"
echo "4. Ejecutar: cd /opt/app && docker-compose up -d"
echo ""
echo "🌐 Acceso a la aplicación:"
echo "Frontend: https://$VPS_IP"
echo "API: https://$VPS_IP/api/"
echo ""
echo "⚠️  Nota: El navegador mostrará advertencia de seguridad"
echo "   debido al certificado autofirmado. Esto es normal."
echo "   Hacer clic en 'Avanzado' y 'Continuar al sitio'"
echo ""
echo "🗄️  Base de datos PostgreSQL con PostGIS configurada"
echo "   Host: postgres (desde contenedores) o localhost:5432 (desde host)"
echo "   Variables de entorno pasadas al backend:"
echo "   - DB_HOST=postgres"
echo "   - DB_PORT=5432"
echo "   - DB_USER=${POSTGRES_USER}"
echo "   - DB_PASS=${POSTGRES_PASSWORD}"
echo "   - DB_NAME=${POSTGRES_DB}"