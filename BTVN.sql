create database products_management;
use products_management;

create table products(
	pro_id char(5) primary key,
    pro_name varchar(100) not null,
    pro_price decimal(10, 2) not null,
    pro_stock int default 0
);

create table orders(
	or_id int primary key auto_increment,
    or_quantity int,
    or_date datetime default current_timestamp,
    pro_id char(5),
    foreign key (pro_id) references products(pro_id)
);

create table history_logs(
	logs_id INT PRIMARY KEY AUTO_INCREMENT,
    event_log varchar(255) not null,
    description text,
    date_logs datetime default current_timestamp
);
insert into products
values('p001', 'Ao so mi', 10000, 5),
('p002', 'Ao thun', 17000, 7),
('p003', 'Ao khoac', 15000, 10),
('p004', 'Quan tay', 30000, 8),
('p005', 'Quan short', 20000, 12);

-- tạo trigger để xử lý các vấn đề sau
-- Yêu cầu 1: trước khi thêm sản phẩm hãy chuyển đổi tên sản phẩm thành chữ hoa

DELIMITER //

	CREATE TRIGGER  trigger_before_insert_products
	BEFORE INSERT ON products 
    FOR EACH ROW
    BEGIN
		-- Logic xử lý chuyển đổi tên thành in hoa
        -- NEW là giá trị mới sau khi thao tác
        -- lưu ý: nếu như ko dùng các thao tác như UPDATE,DELETE mà muốn truy cập vào tên cột thì phải dùng từ khoá NEW hoặc OLD
        SET NEW.pro_name = UPPER(NEW.pro_name);
    END //

DELIMITER ;

insert into products
values('p006', 'Ao ba lo', 20000, 17);

insert into products
values('p007', 'Quan ong loe', 16000,3);

-- New chỉ được sử dụng trong INSERT VÀ UPDATE(new là dữ liệu sắp được thêm)
-- Vấn đề 2: trước khi tạo đơn hàng,phải kiểm tra số lượng tồn kho có đủ hay không

DELIMITER //
CREATE TRIGGER before_insert_orders
BEFORE INSERT ON orders
FOR EACH ROW
	BEGIN
		-- Bước 1: mình phải tạo biến stock để lấy số lượng tồn kho từ bảng products ra
        -- Bước 2: Dùng if else để kiểm tra nếu như sai thì văng ra lỗi 
        DECLARE stock_temp INT DEFAULT 0;
        SET stock_temp = (SELECT pro_stock FROM products WHERE pro_id = NEW.pro_id); -- 3
        IF NEW.or_quantity >  stock_temp -- 3 < 5
			THEN SIGNAL SQLSTATE '45000'
				SET message_text = 'Số lượng trong kho không đủ';
			END IF;
    END //

DELIMITER ;



insert into orders
values(NULL,2,DEFAULT,'p007');

-- Yêu cầu 3: sau khi mua hàng thành công,hãy trừ đi số lượng tồn kho trong bảng products

DELIMITER //
	CREATE TRIGGER trigger_after_insert_orders
    AFTER INSERT ON orders
    FOR EACH ROW
    BEGIN
    -- Dùng update bảng products để cập nhật lại số lượng
    -- dùng old và new
    -- số lượng mới = số lượng cũ - số lượng mua
    UPDATE products
    SET pro_stock = pro_stock - NEW.or_quantity
    WHERE pro_id = NEW.pro_id;
    END //
DELIMITER ;

insert into orders
values(NULL,3,DEFAULT,'p005');
-- yêu cầu 4: Trước khi cập nhật số lượng mua,kiểm tra số lượng cập nhật không được nhỏ hơn số lượng ban đầu
DELIMITER //
	CREATE TRIGGER trigger_before_update_orders
    BEFORE UPDATE ON orders
    FOR EACH ROW
    BEGIN 
		-- dùng if else để kiểm tra NEW.or_quantity < OLD.quantity
         IF NEW.or_quantity < OLD.or_quantity
         THEN SIGNAL SQLSTATE '45000'
				SET message_text = 'Không thể cập nhật số lượng nhỏ hơn số lượng ban đầu';
			END IF;
    END //
		
DELIMITER ;

UPDATE orders
SET or_quantity = 5
WHERE or_id = 2;
-- yêu cầu 5: sau khi thực hiẹn thao tác xoá đơn hàng,lưu lại lịch sử xoá đó vào bảng history_logs để quản ly có thể biết được ai là người xoá và xoá đơn hàn gì


DELIMITER //
	CREATE TRIGGER trigger_after_delete_orders 
    AFTER DELETE ON orders
    FOR EACH ROW
    BEGIN
       INSERT INTO history_logs VALUES
       (null, 'DELETE', 
       CONCAT('Mã đơn hàng xóa: ', OLD.or_id, ' MÃ sản phẩm xóa: ', OLD.pro_id), 
       default);
    END //
DELIMITER ;

DELETE FROM orders
WHERE or_id = 2;
/*
create table history_logs(
	logs_id INT primary key auto_increment,
    event_logs varchar(255) not null,  Lưu sự kiện: Ví dụ Delete, UPdate, Insert
    descriptions text, Mô tả: ví dụ Mã đơn hàng: 2, Mã sản phẩm: p002, 
    date_logs datetime default current_timestamp - Ngày Xóa: 30-07-2026
);
*/
-- yêu cầu 6: sau khi xoá đơn hàng,cập nhật lại số lượng sản phẩm đó vào kho
DELIMITER //

CREATE TRIGGER trigger_after_delete_restore_stock
AFTER DELETE ON orders
FOR EACH ROW
BEGIN
	-- cộng lại số lượng sản phẩm vào kho
    UPDATE products
    SET pro_stock = pro_stock + OLD.or_quantity
    WHERE pro_id = OLD.pro_id;
END //

DELIMITER ;

DELETE FROM orders
WHERE or_id = 1;
-- yêu cầu 7: trước khi cập nhật số lượng mua,phải kiểm tra số lượng tồn kho

DELIMITER //

CREATE TRIGGER trigger_before_update_check_stock
BEFORE UPDATE ON orders
FOR EACH ROW
BEGIN
	-- tạo biến lưu tồn kho
    DECLARE stock_temp INT;
    
    -- lấy tồn kho hiện tại
    SET stock_temp = (
		SELECT pro_stock
        FROM products
        WHERE pro_id = NEW.pro_id
    );
    
    -- kiểm tra phần số lượng tăng thêm
    IF (NEW.or_quantity - OLD.or_quantity) > stock_temp
    THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'So luong ton kho khong du de cap nhat';
    END IF;
    
END //

DELIMITER ;

UPDATE orders
SET or_quantity = 10
WHERE or_id = 1;