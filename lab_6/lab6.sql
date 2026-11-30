--Лабораторная работа №6 касается изучения механизма транзакций.
 --С помощью различных операторов SQL (DDL, DML) определить ситуации автоматической фиксации транзакций.
  --Запустить два окна psql (или Run SQL command line для Oracle).
   --Определить, какой уровень изоляции транзакций установлен. Вызвать ситуацию взаимной блокировки двух транзакций.
   --Проиллюстрировать работу с командами SAVEPOINT, COMMIT и ROLLBACK.
    --Вызвать аномалии несогласованного чтения, записи и сериализации для различных уровней изоляции транзакций.

--\! chcp 866
--\encoding WIN866

-- 1. Проверка уровня изоляции и режима автофиксации
--  & "path_to_psql.exe" -U postgres
SHOW transaction_isolation;
--\echo :AUTOCOMMIT
-- Проверка поведения DDL и DML внутри транзакции
BEGIN;
INSERT INTO v6_groups VALUES (12, 'кибербезопасность');
ALTER TABLE v6_groups ADD COLUMN curator VARCHAR(50);

SELECT * FROM v6_groups;

ROLLBACK;

SELECT * FROM v6_groups;
-- В PostgreSQL автофиксация происходит после каждого оператора(deffault AUTOCOMMIT = on) вне явного блока BEGIN. Внутри транзакции и DML, и DDL можно откатить через ROLLBACK

--2. SAVEPOINT, COMMIT и ROLLBACK
BEGIN;

INSERT INTO v6_groups VALUES (11, 'прикладная химия');
SAVEPOINT sp1;

INSERT INTO v6_groups VALUES (12, 'ошибочный факультет');
UPDATE v6_groups SET faculty = 'биология' WHERE grpno = 11;

SELECT * FROM v6_groups;

-- Откатываемся
ROLLBACK TO SAVEPOINT sp1;

-- Группа 11 осталась с 'прикладная химия', группы 12 нет:
SELECT * FROM v6_groups;

-- Фиксируем
COMMIT;

-- 3. Deadlock
--1)
BEGIN;
UPDATE v6_groups SET faculty = 'матфак 1' WHERE grpno = 1;
UPDATE v6_groups SET faculty = 'физфак 1' WHERE grpno = 3;
--2)
BEGIN;
UPDATE v6_groups SET faculty = 'физфак 2' WHERE grpno = 3;
UPDATE v6_groups SET faculty = 'матфак 2' WHERE grpno = 1;

--4. Аномалии на разных уровнях изоляции
--(Non-Repeatable Read) -- READ COMMITTED
--1) 
BEGIN;
SELECT status FROM v6_proj WHERE id = 10101;
SELECT status FROM v6_proj WHERE id = 10101;
COMMIT; -- Возвращает рабочий, хотя исходное значение новый
--2)
BEGIN;
UPDATE v6_proj SET status = 'рабочий' WHERE id = 10101;
COMMIT;

UPDATE v6_proj SET status = 'новый' WHERE id = 10101;

--(Phantom Read) -- READ COMMITTED
--1) 
BEGIN;
SELECT COUNT(*) FROM v6_proj WHERE status = 'новый';
SELECT COUNT(*) FROM v6_proj WHERE status = 'новый';
COMMIT; -- Возвращает другое количество строк
--2)
BEGIN;
INSERT INTO v6_proj VALUES (99999, 'Тест', 'НИР', 11, '2026-10-01', NULL, 'новый');
COMMIT;

DELETE FROM v6_proj WHERE id = 99999;

-- Аномалия записи -- REPEATABLE READ
--1)
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT status FROM v6_proj WHERE id = 10101;
UPDATE v6_proj SET status = 'в архиве' WHERE id = 10101; -- ERROR:  could not serialize access due to concurrent update
--2)
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT status FROM v6_proj WHERE id = 10101;
UPDATE v6_proj SET status = 'рабочий' WHERE id = 10101;
COMMIT;
UPDATE v6_proj SET status = 'новый' WHERE id = 10101;

-- Аномалия сериализации -- SERIALIZABLE
--1)
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM v6_proj WHERE id_tutor = 0;
UPDATE v6_proj SET status = 'в архиве' WHERE id = 0;
COMMIT;
--2)
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM v6_proj WHERE id_tutor = 0;
UPDATE v6_proj SET status = 'рабочий' WHERE id = 1;
COMMIT;