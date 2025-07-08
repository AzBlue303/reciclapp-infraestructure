-- Script de inicialización de la base de datos
-- Basado en el diagrama de base de datos proporcionado

-- Crear extensión para PostGIS si es necesario para geometry
CREATE EXTENSION IF NOT EXISTS postgis;

-- Crear esquema público si no existe
CREATE SCHEMA IF NOT EXISTS public;

-- Tabla admin (usuarios administradores)
CREATE TABLE IF NOT EXISTS public.admin (
    id SERIAL PRIMARY KEY,
    email CHARACTER VARYING(255) UNIQUE NOT NULL,
    password CHARACTER VARYING(255) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tabla container (contenedores de sensores)
CREATE TABLE IF NOT EXISTS public.container (
    id SERIAL PRIMARY KEY,
    name CHARACTER VARYING(255) NOT NULL,
    location GEOMETRY(Point, 4326),
    ancho INTEGER,
    estado CHARACTER VARYING(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tabla sensor (sensores IoT)
CREATE TABLE IF NOT EXISTS public.sensor (
    id SERIAL PRIMARY KEY,
    name CHARACTER VARYING(255) NOT NULL,
    estado CHARACTER VARYING(50),
    data JSONB,
    type CHARACTER VARYING(100),
    containerid INTEGER REFERENCES public.container(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Crear extensión para funciones de hash si no existe
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Insertar usuario administrador por defecto
-- Usando las variables de entorno definidas en el diagrama
INSERT INTO public.admin (email, password) 
VALUES ('i.perez06@ufromail.cl', '$2b$10$j/ZNgCsu4o.1TDSs6/wkNu9Jrk6kcyXhGAuihmwUe7x6PsJdAdS2K')
ON CONFLICT (email) DO NOTHING;

-- Insertar datos de ejemplo para testing
-- NOTA: Las coordenadas en PostGIS se almacenan como (longitude, latitude)
-- pero en tu API usas [latitude, longitude], por eso se invierten aquí
INSERT INTO public.container (name, location, ancho, estado) 
VALUES 
    ('Plazoleta Municipal', ST_GeomFromText('POINT(-38.743922919952404, -72.61780883775589)', 4326), 200, 'VACIO'),
    ('Ufro', ST_GeomFromText('POINT(-38.745885791325684, -72.61695607339689)', 4326), 150, 'LLENO')
ON CONFLICT DO NOTHING;

-- Insertar sensores de ejemplo
INSERT INTO public.sensor (name, estado, data, type, containerid) 
VALUES 
    ('Sensor Medio', 'FUNCIONANDO', '{"hora": "12:30", "distancia": 10}', 'medio', 1),
    ('Sensor Medio', 'DETENIDO', '{"hora": "12:30", "distancia": 65}', 'medio', 2),
    ('Sensor Tope', 'FALLIDO', '{"hora": "12:30", "distancia": 22.3}', 'tope', 2)
ON CONFLICT DO NOTHING;

-- Crear índices para mejorar el rendimiento
CREATE INDEX IF NOT EXISTS idx_container_location ON public.container USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_sensor_containerid ON public.sensor (containerid);
CREATE INDEX IF NOT EXISTS idx_sensor_type ON public.sensor (type);
CREATE INDEX IF NOT EXISTS idx_sensor_estado ON public.sensor (estado);

-- Crear función para actualizar timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Crear triggers para actualizar timestamp automáticamente
CREATE TRIGGER update_admin_updated_at BEFORE UPDATE ON public.admin 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_container_updated_at BEFORE UPDATE ON public.container 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sensor_updated_at BEFORE UPDATE ON public.sensor 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Otorgar permisos
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO postgres;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO postgres;