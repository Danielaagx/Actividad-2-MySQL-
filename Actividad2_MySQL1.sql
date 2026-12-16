-- TALLER TECHSTORE 
-- Parte A: DDL

-- A1. Recrear la base de datos permite ejecutar todo el archivo varias veces.
DROP DATABASE IF EXISTS techstore;
CREATE DATABASE techstore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE techstore;

-- A2. Tablas y relaciones del modelo entidad-relacion.
CREATE TABLE categoria (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE cliente (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    ciudad VARCHAR(100) NOT NULL,
    fecha_registro DATE DEFAULT (CURRENT_DATE)
);

CREATE TABLE producto (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    precio DECIMAL(10,2) NOT NULL,
    stock INT NOT NULL DEFAULT 0,
    id_categoria INT NULL,
    CONSTRAINT chk_producto_precio CHECK (precio > 0),
    CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria)
        REFERENCES categoria(id) ON DELETE SET NULL
);

CREATE TABLE pedido (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    fecha DATE NOT NULL,
    estado ENUM('PENDIENTE','ENVIADO','ENTREGADO','CANCELADO')
        NOT NULL DEFAULT 'PENDIENTE',
    CONSTRAINT fk_pedido_cliente FOREIGN KEY (id_cliente) REFERENCES cliente(id)
);

CREATE TABLE detalle_pedido (
    id_pedido INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL,
    precio_unitario DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id_pedido, id_producto),
    CONSTRAINT chk_detalle_cantidad CHECK (cantidad > 0),
    CONSTRAINT fk_detalle_pedido FOREIGN KEY (id_pedido)
        REFERENCES pedido(id) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (id_producto)
        REFERENCES producto(id)
);

-- A3. Telefono opcional a cliente ubicado despues del correo.
ALTER TABLE cliente ADD COLUMN telefono VARCHAR(20) NULL AFTER email;

-- A4. Indices solicitados.
-- Filtrar clientes por ciudad resulta mas eficiente con este indice simple.
CREATE INDEX idx_cliente_ciudad ON cliente(ciudad);
-- UNIQUE impide que dos clientes registren el mismo correo.
CREATE UNIQUE INDEX idx_cliente_email ON cliente(email);
-- El indice compuesto ayuda a consultar por fecha y, cuando corresponde, estado.
CREATE INDEX idx_pedido_fecha_estado ON pedido(fecha, estado);
-- FULLTEXT permite buscar palabras en la descripcion.
CREATE FULLTEXT INDEX idx_producto_descripcion ON producto(descripcion);

-- A5. El estado tiene pocos valores diferentes, por lo que un indice aislado
-- suele ser poco selectivo, ademas, aumenta el costo de escrituras asi que es
-- preferible escanear la tabla por completo.

-- Parte B: DML
-- B1. Datos proporcionados en el enunciado, insertados en orden de ID.
INSERT INTO categoria (nombre) VALUES
('Portátiles'), ('Celulares'), ('Accesorios'), ('Drones');

INSERT INTO cliente (nombre, email, telefono, ciudad, fecha_registro) VALUES
('Ana Gómez', 'ana@mail.com', '3001112233', 'Bucaramanga', '2026-01-10'),
('Luis Pérez', 'luis@mail.com', '3104445566', 'Bogotá', '2026-02-05'),
('María Rojas', 'maria@mail.com', NULL, 'Bucaramanga', '2026-03-12'),
('Carlos Díaz', 'carlos@mail.com', '3157778899', 'Medellín', '2026-04-20'),
('Sofía Torres', 'sofia@mail.com', NULL, 'Bogotá', '2026-05-02');

INSERT INTO producto (nombre, descripcion, precio, stock, id_categoria) VALUES
('Laptop Lenovo IdeaPad', 'Portátil liviano para estudiantes con 16GB RAM', 2800000, 10, 1),
('MacBook Air M3', 'Portátil Apple ultradelgado con gran batería', 5900000, 5, 1),
('Samsung Galaxy A55', 'Celular gama media con cámara de 50MP', 1600000, 20, 2),
('iPhone 15', 'Celular Apple con cámara avanzada', 4200000, 8, 2),
('Mouse inalámbrico', 'Mouse ergonómico inalámbrico recargable', 85000, 50, 3),
('Teclado mecánico', 'Teclado mecánico RGB para programadores', 320000, 15, 3),
('Cable HDMI 2m', 'Cable HDMI de alta velocidad 4K', 25000, 100, NULL);

INSERT INTO pedido (id_cliente, fecha, estado) VALUES
(1, '2026-06-01', 'ENTREGADO'),
(2, '2026-06-03', 'ENTREGADO'),
(1, '2026-07-15', 'ENVIADO'),
(3, '2026-08-20', 'PENDIENTE'),
(4, '2026-09-10', 'CANCELADO'),
(2, '2026-10-05', 'PENDIENTE');

INSERT INTO detalle_pedido (id_pedido, id_producto, cantidad, precio_unitario) VALUES
(1, 1, 1, 2800000), (1, 5, 2, 85000),
(2, 3, 1, 1600000), (2, 7, 3, 25000),
(3, 4, 1, 4200000),
(4, 5, 1, 85000), (4, 7, 1, 25000),
(5, 2, 1, 5900000),
(6, 3, 2, 1600000), (6, 5, 1, 85000);

-- B2. Cambiar exclusivamente el pedido 4 a ENVIADO.
UPDATE pedido SET estado = 'ENVIADO' WHERE id = 4;

-- B3. La subconsulta agrupada suma las unidades de pedidos no cancelados.
-- LEFT JOIN conserva los productos sin ventas y evita descontarles stock.
UPDATE producto AS p
LEFT JOIN (
    SELECT d.id_producto, SUM(d.cantidad) AS unidades
    FROM detalle_pedido AS d
    INNER JOIN pedido AS pe ON pe.id = d.id_pedido
    WHERE pe.estado <> 'CANCELADO'
    GROUP BY d.id_producto
) AS v ON v.id_producto = p.id
SET p.stock = p.stock - COALESCE(v.unidades, 0);

-- B4. Insertar un cliente de prueba y luego borrarlo mediante un WHERE por correo.
INSERT INTO cliente (nombre, email, ciudad)
VALUES ('Cliente de prueba', 'test@mail.com', 'Cali');
DELETE FROM cliente WHERE email = 'test@mail.com';

-- Parte C: DQL
-- JOINs

-- C1. INNER JOIN muestra solo productos que tienen categoria relacionada.
-- Cable HDMI no aparece porque id_categoria es NULL lo que quiere decir que no tiene una categoria
-- asignada.
SELECT p.nombre AS producto, c.nombre AS categoria, p.precio
FROM producto AS p
INNER JOIN categoria AS c ON c.id = p.id_categoria
ORDER BY p.id;

-- C2. LEFT JOIN conserva todos los clientes aunque estos no tengan pedidos, este lo
-- que hace es priorizar la tabla de la derecha.
SELECT c.nombre AS cliente, pe.id AS id_pedido, pe.fecha
FROM cliente AS c
LEFT JOIN pedido AS pe ON pe.id_cliente = c.id
ORDER BY c.id, pe.id;

-- C3. LEFT JOIN e IS NULL identifican clientes sin pedidos relacionados, lo use para incluir 
-- clientes sin pedidos y que luego se filte.
SELECT c.nombre AS cliente
FROM cliente AS c
LEFT JOIN pedido AS pe ON pe.id_cliente = c.id
WHERE pe.id IS NULL;

-- C4. RIGHT JOIN conserva todas las categorias aunque no tengan productos.
SELECT c.nombre AS categoria, p.nombre AS producto
FROM producto AS p
RIGHT JOIN categoria AS c ON c.id = p.id_categoria
ORDER BY c.id, p.id;

-- C5. UNION simula FULL OUTER JOIN: incluye productos sin categoria
-- y categorias sin productos, es decir incluyendo elemtos suelttos de ambod lados.
-- UNION elimina filas duplicadas.
SELECT p.nombre AS producto, c.nombre AS categoria
FROM producto AS p
LEFT JOIN categoria AS c ON c.id = p.id_categoria
UNION
SELECT p.nombre AS producto, c.nombre AS categoria
FROM producto AS p
RIGHT JOIN categoria AS c ON c.id = p.id_categoria;

-- C6. INNER JOIN de cuatro tablas, esto para realizar uniones de cada pedido con su cliente
-- producto, cantidad, precio y subtotal.
SELECT pe.id AS pedido, c.nombre AS cliente, p.nombre AS producto,
       d.cantidad, d.precio_unitario,
       d.cantidad * d.precio_unitario AS subtotal
FROM pedido AS pe
INNER JOIN cliente AS c ON c.id = pe.id_cliente
INNER JOIN detalle_pedido AS d ON d.id_pedido = pe.id
INNER JOIN producto AS p ON p.id = d.id_producto
ORDER BY pe.id, p.id;

-- Subconsultas

-- C7. Subconsulta en WHERE productos que tienen un precio mayor a lo que es el promedio
-- de todos los productos.
SELECT nombre, precio FROM producto
WHERE precio > (SELECT AVG(precio) FROM producto)
ORDER BY id;

-- C8. IN obtiene clientes vinculados, es decir que han comprado 
-- un producto de la categoria Celulares.
SELECT nombre FROM cliente
WHERE id IN (
    SELECT pe.id_cliente
    FROM pedido AS pe
    INNER JOIN detalle_pedido AS d ON d.id_pedido = pe.id
    INNER JOIN producto AS p ON p.id = d.id_producto
    INNER JOIN categoria AS c ON c.id = p.id_categoria
    WHERE c.nombre = 'Celulares'
)
ORDER BY id;

-- C9. FROM crea una tabla derivada de totales por pedido; AVG los promedia.
-- Se incluyen todos los pedidos, incluso el cancelado, segun el enunciado.
SELECT ROUND(AVG(t.total_pedido), 2) AS promedio_por_pedido
FROM (
    SELECT d.id_pedido, SUM(d.cantidad * d.precio_unitario) AS total_pedido
    FROM detalle_pedido AS d
    GROUP BY d.id_pedido
) AS t;

-- C10. Subconsulta en SELECT cuenta los pedidos por cliente; COUNT devuelve 0.
SELECT c.nombre,
       (SELECT COUNT(*) FROM pedido AS pe WHERE pe.id_cliente = c.id) AS numero_pedidos
FROM cliente AS c
ORDER BY c.id;

-- C11. Subconsulta correlacionada calcula el promedio de la categoria
-- correspondiente al producto de la fila externa.
SELECT p.nombre, p.precio
FROM producto AS p
WHERE p.precio > (
    SELECT AVG(p2.precio)
    FROM producto AS p2
    WHERE p2.id_categoria = p.id_categoria
)
ORDER BY p.id;

-- C12. HAVING filtra totales por cliente superiores al promedio de los
-- clientes que han comprado, incluyendo pedidos cancelados para ajustarse
-- a los resultados esperados del taller.
SELECT c.nombre, SUM(d.cantidad * d.precio_unitario) AS total_comprado
FROM cliente AS c
INNER JOIN pedido AS pe ON pe.id_cliente = c.id
INNER JOIN detalle_pedido AS d ON d.id_pedido = pe.id
GROUP BY c.id, c.nombre
HAVING SUM(d.cantidad * d.precio_unitario) > (
    SELECT AVG(t.total_cliente)
    FROM (
        SELECT pe2.id_cliente,
               SUM(d2.cantidad * d2.precio_unitario) AS total_cliente
        FROM pedido AS pe2
        INNER JOIN detalle_pedido AS d2 ON d2.id_pedido = pe2.id
        GROUP BY pe2.id_cliente
    ) AS t
)
ORDER BY c.id;

-- C13. JOIN, clientes que compraro el poducto que tiene el menor valor economuco
-- obteniendo el precio.
SELECT DISTINCT c.nombre AS cliente
FROM cliente AS c
INNER JOIN pedido AS pe ON pe.id_cliente = c.id
INNER JOIN detalle_pedido AS d ON d.id_pedido = pe.id
INNER JOIN producto AS p ON p.id = d.id_producto
WHERE p.precio = (SELECT MIN(precio) FROM producto)
ORDER BY c.id;

-- Indices

-- C14. EXPLAIN permite comprobar el indice para el filtro de ciudad.
-- El indice candidato en key es idx_cliente_ciudad, por el bajo numero
-- de filas, se preferiere un recorrido completo y mostrar key = NULL.
EXPLAIN SELECT * FROM cliente WHERE ciudad = 'Bucaramanga';

-- C15. El indice compuesto idx_pedido_fecha_estado empieza por fecha,
-- por lo que sirve para rangos de fecha. Con solo seis pedidos, el optimizador
-- puede optar por recorrer la tabla y no usarlo (key = NULL).
EXPLAIN SELECT * FROM pedido
WHERE fecha BETWEEN '2026-06-01' AND '2026-07-31';

-- C16. MATCH ... AGAINST en productos que tengan en su descripción contengan 'portatil' .
SELECT id, nombre, descripcion
FROM producto
WHERE MATCH(descripcion) AGAINST('portátil' IN NATURAL LANGUAGE MODE);

-- Vistas

-- C17. Vista que relaciona pedidos, clientes, productos y categorias.
-- LEFT JOIN permite mostrar 'Sin categoría' cuando la clave es NULL.
CREATE VIEW vista_detalle_ventas AS
SELECT pe.id AS id_pedido, pe.fecha, pe.estado,
       c.id AS id_cliente, c.nombre AS cliente, c.ciudad,
       p.nombre AS producto,
       COALESCE(cat.nombre, 'Sin categoría') AS categoria,
       d.cantidad, d.cantidad * d.precio_unitario AS subtotal
FROM pedido AS pe
INNER JOIN cliente AS c ON c.id = pe.id_cliente
INNER JOIN detalle_pedido AS d ON d.id_pedido = pe.id
INNER JOIN producto AS p ON p.id = d.id_producto
LEFT JOIN categoria AS cat ON cat.id = p.id_categoria;

-- C18. Esta vista limita la exposicion de datos al omitir correo y telefono.
-- Su uso puede restringirse a usuarios que no deban ver datos de contacto.
CREATE VIEW vista_clientes_publicos AS
SELECT id, nombre, ciudad FROM cliente;

-- C19. La vista usa C17 y excluye pedidos cancelados en sus agregados.
CREATE VIEW vista_ventas_por_categoria AS
SELECT categoria, SUM(cantidad) AS unidades,
       SUM(subtotal) AS total_vendido
FROM vista_detalle_ventas
WHERE estado <> 'CANCELADO'
GROUP BY categoria;

-- C20. Consultar las tres vistas.
SELECT * FROM vista_detalle_ventas ORDER BY id_pedido, producto;
SELECT * FROM vista_clientes_publicos ORDER BY id;
SELECT * FROM vista_ventas_por_categoria ORDER BY total_vendido DESC;

-- LEFT JOIN incluye usuarios sin ventas; solo se suman pedidos no cancelados.
SELECT cp.id, cp.nombre, cp.ciudad,
       COALESCE(SUM(CASE WHEN dv.estado <> 'CANCELADO'
                         THEN dv.subtotal ELSE 0 END), 0) AS total_vendido
FROM vista_clientes_publicos AS cp
LEFT JOIN vista_detalle_ventas AS dv ON dv.id_cliente = cp.id
GROUP BY cp.id, cp.nombre, cp.ciudad
ORDER BY cp.id;

-- C21. ALTER VIEW incorpora el telefono y sustituye valores NULL.
ALTER VIEW vista_clientes_publicos AS
SELECT id, nombre, ciudad, COALESCE(telefono, 'No registra') AS telefono
FROM cliente;

-- Mostrar las vistas antes de eliminar la indicada.
SHOW FULL TABLES FROM techstore WHERE Table_type = 'VIEW';

-- Eliminar la vista publica y el indice de ciudad solicitados.
DROP VIEW vista_clientes_publicos;
DROP INDEX idx_cliente_ciudad ON cliente;
