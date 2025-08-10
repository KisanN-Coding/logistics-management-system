-- SAFE RESET: turn off FK checks, drop any old tables, then re-enable checks
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Delivery_Performance;
DROP TABLE IF EXISTS Shipments;
DROP TABLE IF EXISTS Inventory;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Routes;
DROP TABLE IF EXISTS Warehouses;
DROP TABLE IF EXISTS Vendors;
SET FOREIGN_KEY_CHECKS = 1;

-- Create database and switch to it
CREATE DATABASE IF NOT EXISTS logistics_db
  DEFAULT CHARACTER SET = utf8mb4
  DEFAULT COLLATE = utf8mb4_unicode_ci;
  
USE logistics_db;

-- Vendors
CREATE TABLE Vendors (
  vendor_id INT AUTO_INCREMENT PRIMARY KEY,
  vendor_name VARCHAR(100) NOT NULL,
  contact_name VARCHAR(100),
  phone VARCHAR(20),
  email VARCHAR(100) UNIQUE,
  address TEXT,
  rating DECIMAL(2,1) DEFAULT 5.0 CHECK (rating BETWEEN 0 AND 5),
  active_status BOOLEAN DEFAULT TRUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Warehouses
CREATE TABLE Warehouses (
  warehouse_id INT AUTO_INCREMENT PRIMARY KEY,
  warehouse_name VARCHAR(100) NOT NULL,
  location_city VARCHAR(100) NOT NULL,
  location_state VARCHAR(100) NOT NULL,
  capacity INT CHECK (capacity >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Products
CREATE TABLE Products (
  product_id INT AUTO_INCREMENT PRIMARY KEY,
  product_name VARCHAR(150) NOT NULL,
  category VARCHAR(100),
  vendor_id INT NULL,
  unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
  FOREIGN KEY (vendor_id) REFERENCES Vendors(vendor_id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Inventory
CREATE TABLE Inventory (
  inventory_id INT AUTO_INCREMENT PRIMARY KEY,
  warehouse_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT DEFAULT 0 CHECK (quantity >= 0),
  last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (warehouse_id) REFERENCES Warehouses(warehouse_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (product_id) REFERENCES Products(product_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE KEY uk_inventory_warehouse_product (warehouse_id, product_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Routes
CREATE TABLE Routes (
  route_id INT AUTO_INCREMENT PRIMARY KEY,
  start_location VARCHAR(100) NOT NULL,
  end_location VARCHAR(100) NOT NULL,
  distance_km DECIMAL(8,2) CHECK (distance_km >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Shipments (central fact table)
CREATE TABLE Shipments (
  shipment_id INT AUTO_INCREMENT PRIMARY KEY,
  route_id INT NOT NULL,
  product_id INT NOT NULL,
  warehouse_id INT NOT NULL,
  quantity INT NOT NULL CHECK (quantity > 0),
  dispatch_date DATE NOT NULL,
  expected_delivery_date DATE NOT NULL,
  actual_delivery_date DATE DEFAULT NULL,
  status ENUM('Pending','In Transit','Delivered','Delayed','Cancelled') DEFAULT 'Pending',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (route_id) REFERENCES Routes(route_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (product_id) REFERENCES Products(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (warehouse_id) REFERENCES Warehouses(warehouse_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Delivery performance (analytics helper)
CREATE TABLE Delivery_Performance (
  performance_id INT AUTO_INCREMENT PRIMARY KEY,
  shipment_id INT NOT NULL,
  delay_days INT DEFAULT 0 CHECK (delay_days >= 0),
  delivery_success BOOLEAN DEFAULT TRUE,
  FOREIGN KEY (shipment_id) REFERENCES Shipments(shipment_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Useful indexes to speed analytics queries
CREATE INDEX idx_products_vendor ON Products(vendor_id);
CREATE INDEX idx_shipments_route ON Shipments(route_id);
CREATE INDEX idx_shipments_product ON Shipments(product_id);
CREATE INDEX idx_shipments_dispatch_date ON Shipments(dispatch_date);
CREATE INDEX idx_shipments_expected_date ON Shipments(expected_delivery_date);
CREATE INDEX idx_inventory_product ON Inventory(product_id);

-- Verifying the schema

-- Checking the created tables
SHOW TABLES;

-- Inspecting columns and constraints
DESCRIBE Shipments;

--
SHOW CREATE TABLE Shipments;