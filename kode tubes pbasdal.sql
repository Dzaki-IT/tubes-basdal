-- 1. Buat Database
CREATE DATABASE IF NOT EXISTS koperasi_db;
USE koperasi_db;

-- 2. Tabel (Sesuai ERD & Pemisahan User/Admin)
CREATE TABLE anggota (
    id_anggota INT PRIMARY KEY AUTO_INCREMENT,
    nama VARCHAR(100) NOT NULL,
    alamat TEXT,
    telepon VARCHAR(20)
);

CREATE TABLE users (
    id_user INT PRIMARY KEY AUTO_INCREMENT,
    id_anggota INT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin', 'anggota') DEFAULT 'anggota',
    FOREIGN KEY (id_anggota) REFERENCES anggota(id_anggota) ON DELETE CASCADE
);

CREATE TABLE simpanan (
    id_simpanan INT PRIMARY KEY AUTO_INCREMENT,
    id_anggota INT,
    jenis_simpanan ENUM('Pokok', 'Wajib', 'Sukarela'),
    jumlah DECIMAL(15,2),
    tanggal_simpan DATE,
    FOREIGN KEY (id_anggota) REFERENCES anggota(id_anggota) ON DELETE CASCADE
);

CREATE TABLE pinjaman (
    id_pinjaman INT PRIMARY KEY AUTO_INCREMENT,
    id_anggota INT,
    jumlah_pinjam DECIMAL(15,2),
    sisa_pinjaman DECIMAL(15,2),
    tanggal_pinjam DATE,
    status ENUM('Belum Lunas', 'Lunas') DEFAULT 'Belum Lunas',
    FOREIGN KEY (id_anggota) REFERENCES anggota(id_anggota) ON DELETE CASCADE
);

CREATE TABLE angsuran (
    id_angsuran INT PRIMARY KEY AUTO_INCREMENT,
    id_pinjaman INT,
    jumlah_bayar DECIMAL(15,2),
    tanggal_bayar DATE,
    FOREIGN KEY (id_pinjaman) REFERENCES pinjaman(id_pinjaman) ON DELETE CASCADE
);

-- 3. DCL (Data Control Language)
DROP USER IF EXISTS 'admin_koperasi'@'localhost';
DROP USER IF EXISTS 'anggota_koperasi'@'localhost';
FLUSH PRIVILEGES;


CREATE USER 'admin_koperasi'@'localhost' IDENTIFIED BY 'admin123';
CREATE USER 'anggota_koperasi'@'localhost' IDENTIFIED BY 'anggota123';


GRANT ALL PRIVILEGES ON koperasi_db.* TO 'admin_koperasi'@'localhost';
GRANT SELECT ON koperasi_db.* TO 'anggota_koperasi'@'localhost';

FLUSH PRIVILEGES;

SELECT User, Host FROM mysql.user;

-- 4. View (Mencakup Join, Alias, dan Operator)
CREATE VIEW v_detail_pinjaman AS
SELECT 
    a.nama AS nama_anggota, 
    p.jumlah_pinjam, 
    p.sisa_pinjaman,
    (p.jumlah_pinjam - p.sisa_pinjaman) AS total_telah_dibayar
FROM anggota AS a
JOIN pinjaman AS p ON a.id_anggota = p.id_anggota
WHERE p.status = 'Belum Lunas';

-- 5. Function, Grouping, Sorting (Disimpan sebagai View agar rapi)
CREATE VIEW v_rekap_simpanan AS
SELECT 
    id_anggota, 
    SUM(jumlah) AS total_simpanan
FROM simpanan
GROUP BY id_anggota
ORDER BY total_simpanan DESC;

-- 6. Stored Procedure
DELIMITER //
CREATE PROCEDURE tambah_angsuran(
    IN p_id_pinjaman INT, 
    IN p_jumlah_bayar DECIMAL(15,2), 
    IN p_tanggal DATE
)
BEGIN
    INSERT INTO angsuran (id_pinjaman, jumlah_bayar, tanggal_bayar) 
    VALUES (p_id_pinjaman, p_jumlah_bayar, p_tanggal);
END //
DELIMITER ;

-- 7. Nested Query (Disimpan sebagai View agar rapi)
CREATE VIEW v_anggota_pinjaman_besar AS
SELECT nama, telepon FROM anggota 
WHERE id_anggota IN (
    SELECT id_anggota FROM pinjaman WHERE jumlah_pinjam > 5000000
);

-- 8. Trigger (Otomatis mengurangi sisa pinjaman & update status jika lunas)
DELIMITER //
CREATE TRIGGER trg_after_angsuran
AFTER INSERT ON angsuran
FOR EACH ROW
BEGIN
    -- Kurangi sisa pinjaman
    UPDATE pinjaman 
    SET sisa_pinjaman = sisa_pinjaman - NEW.jumlah_bayar
    WHERE id_pinjaman = NEW.id_pinjaman;
    
    -- Update status menjadi Lunas jika sisa pinjaman <= 0
    UPDATE pinjaman
    SET status = 'Lunas'
    WHERE id_pinjaman = NEW.id_pinjaman AND sisa_pinjaman <= 0;
END //
DELIMITER ;

ALTER TABLE users CHANGE username email VARCHAR(100) UNIQUE NOT NULL;


INSERT INTO anggota (nama, alamat, telepon) 
VALUES ('Administrator', 'Kantor Pusat', '0800000000');

INSERT INTO users (id_anggota, email, password, role) 
VALUES (LAST_INSERT_ID(), 'admin@koperasi.com', 'admin123', 'admin');

SELECT*FROM users;

SELECT * FROM v_detail_pinjaman;

SELECT * FROM v_rekap_simpanan;