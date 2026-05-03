SET foreign_key_checks = 0;
DROP TABLE IF EXISTS weeklyschedule CASCADE;
DROP TABLE IF EXISTS day CASCADE;
DROP TABLE IF EXISTS year CASCADE;
DROP TABLE IF EXISTS flight CASCADE;
DROP TABLE IF EXISTS factors CASCADE;
DROP TABLE IF EXISTS route CASCADE;
DROP TABLE IF EXISTS airport CASCADE;
DROP TABLE IF EXISTS reservation CASCADE;
DROP TABLE IF EXISTS passenger CASCADE;
DROP TABLE IF EXISTS reservs CASCADE;
DROP TABLE IF EXISTS ticket CASCADE;
DROP TABLE IF EXISTS booking CASCADE;
DROP TABLE IF EXISTS contact CASCADE;

DROP PROCEDURE IF EXISTS addYear;
DROP PROCEDURE IF EXISTS addDay;
DROP PROCEDURE IF EXISTS addDestination;
DROP PROCEDURE IF EXISTS addRoute;
DROP PROCEDURE IF EXISTS addFlight;
DROP PROCEDURE IF EXISTS addTicket;
DROP PROCEDURE IF EXISTS addReservation;
DROP PROCEDURE IF EXISTS addPassenger;
DROP PROCEDURE IF EXISTS addContact;
DROP PROCEDURE IF EXISTS addPayment;

DROP FUNCTION IF EXISTS calculatePrice;
DROP FUNCTION IF EXISTS calculateFreeSeats;

DROP TRIGGER IF EXISTS ticketTrigger;

DROP VIEW IF EXISTS allFlights;
 
SET foreign_key_checks = 1;


/*################################################################# Tables #################################################################*/
SELECT 'Creating table' AS 'Message';

CREATE TABLE weeklyschedule
(dayid int, 
departuretime TIME,
scheduleid int NOT NULL AUTO_INCREMENT,
routeid int,

PRIMARY KEY(scheduleid));


CREATE TABLE day
(dayid int NOT NULL AUTO_INCREMENT, 
dayname VARCHAR(10),
weekdayfactor double,
year int,

PRIMARY KEY(dayid));


CREATE TABLE year
(currentyear int, 
profitfactor double,

PRIMARY KEY(currentyear));

CREATE TABLE flight
(flightnumber int NOT NULL AUTO_INCREMENT, 
weeknumber int,
scheduleid int,

PRIMARY KEY(flightnumber));

CREATE TABLE factors
(routeid int, 
year int,
routeprice double,

PRIMARY KEY(routeid,year));

CREATE TABLE route
(routeid int NOT NULL AUTO_INCREMENT, 
arrivalcitycode VARCHAR(3),
departurecitycode VARCHAR(3),
year int,

PRIMARY KEY(routeid));

CREATE TABLE airport
(country VARCHAR(30), 
airportname VARCHAR(30),
airportcode VARCHAR(3),

PRIMARY KEY(airportcode));


CREATE TABLE reservation
(reservationnumber int NOT NULL AUTO_INCREMENT, 
flightnumber int,
contactpassportnumber int,
numberofreservedpassengers int DEFAULT NULL,
paymentstatus BOOLEAN DEFAULT FALSE,

PRIMARY KEY(reservationnumber));

CREATE TABLE passenger
(name VARCHAR(30),
passportnumber int,

PRIMARY KEY(passportnumber));

CREATE TABLE reservs
(passportnumber int,
reservationnumber int,

PRIMARY KEY(passportnumber,reservationnumber));

CREATE TABLE ticket
(passportnumber int,
bookingnumber int,
ticketnumber int,

PRIMARY KEY(passportnumber,bookingnumber));

CREATE TABLE booking
(bookingnumber int,
creaditcardholder VARCHAR(30),
totalprice double,
creditcardnumber bigint,

PRIMARY KEY(bookingnumber));

CREATE TABLE contact
(email VARCHAR(30),
phonenumber bigint,
passportnumber int,


PRIMARY KEY(passportnumber));

/*################################################################# Foreign Keys #################################################################*/


SELECT 'creating foreign keys' AS 'message';
ALTER TABLE day ADD CONSTRAINT fk_year_day FOREIGN KEY (year) REFERENCES year(currentyear);
ALTER TABLE weeklyschedule ADD CONSTRAINT fk_dayid FOREIGN KEY (dayid) REFERENCES day(dayid);

ALTER TABLE weeklyschedule ADD CONSTRAINT fk_routeid_week FOREIGN KEY (routeid) REFERENCES route(routeid);
ALTER TABLE factors ADD CONSTRAINT fk_routeid_fac FOREIGN KEY (routeid) REFERENCES route(routeid);

ALTER TABLE factors ADD CONSTRAINT fk_year_fac FOREIGN KEY (year) REFERENCES year(currentyear);
ALTER TABLE flight ADD CONSTRAINT fk_flight_scheduleid FOREIGN KEY (scheduleid) REFERENCES weeklyschedule(scheduleid);

ALTER TABLE route ADD CONSTRAINT fk_route_arrivalcitycode FOREIGN KEY (arrivalcitycode) REFERENCES airport(airportcode);
ALTER TABLE route ADD CONSTRAINT fk_route_departurecitycode FOREIGN KEY (departurecitycode) REFERENCES airport(airportcode);

ALTER TABLE reservation ADD CONSTRAINT fk_flight_flightnum FOREIGN KEY (flightnumber) REFERENCES flight(flightnumber);
ALTER TABLE reservation ADD CONSTRAINT fk_passportnr_reserv_contact FOREIGN KEY (contactpassportnumber) REFERENCES contact(passportnumber);

ALTER TABLE reservs ADD CONSTRAINT fk_passportnr_reservs FOREIGN KEY (passportnumber) REFERENCES passenger(passportnumber);
ALTER TABLE reservs ADD CONSTRAINT fk_reservationnr_reservs FOREIGN KEY (reservationnumber) REFERENCES reservation(reservationnumber);

ALTER TABLE ticket ADD CONSTRAINT fk_passportnr_ticket FOREIGN KEY (passportnumber) REFERENCES passenger(passportnumber);
ALTER TABLE ticket ADD CONSTRAINT fk_bokkingnr_ticket FOREIGN KEY (bookingnumber) REFERENCES booking(bookingnumber);

ALTER TABLE booking ADD CONSTRAINT fk_bokkingnr_booking FOREIGN KEY (bookingnumber) REFERENCES reservation(reservationnumber);
ALTER TABLE contact ADD CONSTRAINT fk_passpornnr_contact FOREIGN KEY (passportnumber) REFERENCES passenger(passportnumber);


/*################################################################# Procedures #################################################################*/
delimiter //
CREATE PROCEDURE addYear(IN newyear int, IN newproffac double)
BEGIN
INSERT INTO year(currentyear,profitfactor) VALUES(newyear,newproffac);
END;//
delimiter ;

delimiter //
CREATE PROCEDURE addDay(IN newyear int, IN newday VARCHAR(10), IN weekdayfac double)
BEGIN
INSERT INTO day(year,dayname,weekdayfactor) VALUES(newyear,newday,weekdayfac);
END;//
delimiter ;

delimiter //
CREATE PROCEDURE addDestination(IN airport_code VARCHAR(3), IN airport_name VARCHAR(30), IN country VARCHAR(30))
BEGIN
INSERT INTO airport(airportcode,airportname,country) VALUES(airport_code,airport_name,country);
END;//
delimiter ;

delimiter //   
CREATE PROCEDURE addTicket(IN in_passportnr int,IN in_bookingnr int,IN in_ticketnr int)
BEGIN
    INSERT INTO ticket(passportnumber,bookingnumber,ticketnumber) VALUES(in_passportnr,in_bookingnr,in_ticketnr);
END;//
delimiter ;

/* <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< addRoute >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>  */

delimiter //
CREATE PROCEDURE addRoute(IN dep_airport_code VARCHAR(3), IN arr_airport_code VARCHAR(3),IN newyear int, IN routeprice double)
BEGIN

DECLARE test int;
DECLARE cid int;

SELECT COUNT(*) INTO test FROM route WHERE arrivalcitycode = arr_airport_code AND departurecitycode = dep_airport_code;
IF test = 0
    THEN
    INSERT INTO route(departurecitycode,arrivalcitycode) VALUES(dep_airport_code,arr_airport_code);
    SELECT routeid INTO cid FROM route WHERE arrivalcitycode = arr_airport_code AND departurecitycode = dep_airport_code;
END IF;

SELECT COUNT(*) INTO test FROM factors WHERE routeid = cid AND year = newyear;

IF test = 0 THEN
    -- If the combination does not exist, insert it into the factors table
    SELECT routeid INTO cid FROM route WHERE arrivalcitycode = arr_airport_code AND departurecitycode = dep_airport_code;

    INSERT INTO factors(routeid, year, routeprice) 
    VALUES(cid, newyear, routeprice);
END IF;

END;//
delimiter ;

/* <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< addFlight >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>  */


delimiter //    
CREATE PROCEDURE addFlight(IN dep_airport_code VARCHAR(3), IN arr_airport_code VARCHAR(3), IN newyear int, IN newday VARCHAR(10),IN departure_time TIME)
BEGIN


DECLARE n int;
SET n = 1;


SET @wantedDayId =(SELECT dayid FROM day WHERE year = newyear AND dayname = newday); 

SET @wantedRouteId = (SELECT routeid FROM route WHERE arrivalcitycode = arr_airport_code AND departurecitycode = dep_airport_code);

INSERT INTO weeklyschedule(dayid,departuretime,routeid) VALUES(@wantedDayId,departure_time,@wantedRouteId);

SET @wantedscheduleID = (SELECT scheduleid FROM weeklyschedule WHERE dayid = @wantedDayId AND routeid = @wantedRouteId AND departuretime = departure_time); 

WHILE n<=52 do
INSERT INTO flight(weeknumber,scheduleid) VALUES(n,@wantedscheduleID);
SET n= n+1;
END WHILE;

END;//
delimiter ;

/* <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< addReservation >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>  */

delimiter //

CREATE PROCEDURE addReservation(
    IN departure_airport_code VARCHAR(3), 
    IN arrival_airport_code VARCHAR(3), 
    IN year int, 
    IN week int, 
    IN day VARCHAR(10), 
    IN time TIME, 
    IN number_of_passengers int, 
    OUT output_reservation_nr int
)
BEGIN
    DECLARE flight_exists int;
    DECLARE available_seats int;
    DECLARE flightnumber int;

    /* Check if a flight with the specifed attributes exist */
    SET flight_exists = (SELECT COUNT(*)
                         FROM flight f
                         JOIN weeklyschedule ws ON f.scheduleid = ws.scheduleid
                         JOIN day d ON ws.dayid = d.dayid
                         JOIN route r ON ws.routeid = r.routeid
                         WHERE r.departurecitycode = departure_airport_code
                         AND r.arrivalcitycode = arrival_airport_code
                         AND d.year = year
                         AND f.weeknumber = week
                         AND d.dayname = day
                         AND ws.departuretime = time);

    IF flight_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There exist no flight for the given route, date and time';
    /* If the flight exists, get its number */
    ELSE
        SELECT f.flightnumber INTO flightnumber
        FROM flight f
        JOIN weeklyschedule ws ON f.scheduleid = ws.scheduleid
        JOIN day d ON ws.dayid = d.dayid
        JOIN route r ON ws.routeid = r.routeid
        WHERE r.departurecitycode = departure_airport_code
        AND r.arrivalcitycode = arrival_airport_code
        AND d.year = year
        AND f.weeknumber = week
        AND d.dayname = day
        AND ws.departuretime = time;

        
        SET available_seats = calculateFreeSeats(flightnumber);

        IF available_seats < number_of_passengers THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There are not enough seats available on the chosen flight';
        ELSE
            /* Make reservation */
            INSERT INTO reservation (flightnumber, contactpassportnumber, numberofreservedpassengers) 
            VALUES (flightnumber, NULL, number_of_passengers);

            /* LAST_INSERT_ID() to retreive last automatically generated number from "AUTO_INCREMENT" */
            SET output_reservation_nr = LAST_INSERT_ID();
        END IF;
    END IF;
END//

delimiter ;

/* <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< addPassenger >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> */
delimiter //

CREATE PROCEDURE addPassenger(
    IN reservation_nr int, 
    IN passport_number int, 
    IN name VARCHAR(30)
)
BEGIN
    
    IF (SELECT COUNT(*) FROM reservation WHERE reservationnumber = reservation_nr) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The given reservation number does not exist';
    ELSE
            IF (SELECT paymentstatus FROM reservation WHERE reservationnumber = reservation_nr) = TRUE THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The booking has already been payed and no futher passengers can be added';
            ELSE

                    
                    INSERT INTO passenger (passportnumber, name) VALUES (passport_number, name)
                    ON DUPLICATE KEY UPDATE name = VALUES(name);

                    /* Add passenger to reservation */
                    INSERT INTO reservs (passportnumber, reservationnumber) VALUES (passport_number, reservation_nr);

            END IF;
    END IF;
END//

delimiter ;

/* <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< addContact >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> */


delimiter //

CREATE PROCEDURE addContact(
    IN reservation_nr int,
    IN passport_number int, 
    IN email VARCHAR(30), 
    IN phone bigint
)
BEGIN
    IF (SELECT COUNT(*) FROM reservation WHERE reservationnumber = reservation_nr) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The given reservation number does not exist';
    ELSE
            
            IF (SELECT COUNT(*) 
                FROM reservs 
                WHERE reservationnumber = reservation_nr 
                AND passportnumber = passport_number) = 0 THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The person is not a passenger of the reservation';
            ELSE
                
                INSERT INTO contact (passportnumber, email, phonenumber) VALUES (passport_number, email, phone)
                ON DUPLICATE KEY UPDATE email = VALUES(email), phonenumber = VALUES(phonenumber);

                /* Update the reservation's contact person */
                UPDATE reservation SET contactpassportnumber = passport_number WHERE reservationnumber = reservation_nr;
            END IF;
    END IF;
END//

delimiter ;

/* <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< addPayment >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> */
delimiter //

CREATE PROCEDURE addPayment(
    IN reservation_nr int,
    IN cardholder_name VARCHAR(30),
    IN credit_card_number bigint
)
BEGIN
    DECLARE reservation_exists int;
    DECLARE contact_exists int;
    DECLARE passenger_in_reservation int;
    DECLARE seat_price_for_one double;
    DECLARE payment_amount double;
    DECLARE number_of_passengers_to_pay int;
    DECLARE res_flightnr int;
    DECLARE available_seats_check int;
    DECLARE res_seats int;
    DECLARE testing1 int;
    


    SET reservation_exists = (SELECT COUNT(*) FROM reservation WHERE reservationnumber = reservation_nr);

    IF reservation_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The given reservation number does not exist';
    ELSE

        SET contact_exists = (SELECT COUNT(*) FROM reservation WHERE reservationnumber = reservation_nr AND contactpassportnumber IS NOT NULL);

        IF contact_exists = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The reservation has no contact yet';
        ELSE
                SET seat_price_for_one = calculatePrice(res_flightnr);
                SELECT COUNT(*) INTO number_of_passengers_to_pay
                FROM reservs
                WHERE reservation_nr = reservationnumber;
                SET payment_amount = seat_price_for_one * number_of_passengers_to_pay;

                /* Add booking */
                INSERT INTO booking (bookingnumber, creaditcardholder, totalprice, creditcardnumber) 
                VALUES (reservation_nr, cardholder_name, payment_amount, credit_card_number);
                /*TEST AHMED*/
                SET res_flightnr = (SELECT flightnumber FROM reservation where reservation_nr = reservationnumber);
                SET available_seats_check = calculateFreeSeats(res_flightnr);


                IF available_seats_check >= number_of_passengers_to_pay THEN
                SELECT SLEEP(5);
                 /* This to prevent adding passengers if the reservation became a booking (if the reservation is paid) */
                UPDATE reservation 
                SET paymentstatus = TRUE
                WHERE reservationnumber = reservation_nr; 
                ELSE
                    DELETE FROM ticket WHERE bookingnumber = reservation_nr;
                    DELETE FROM reservs WHERE reservationnumber = reservation_nr;
                    DELETE FROM booking WHERE bookingnumber = reservation_nr;

                    DELETE FROM reservation WHERE reservationnumber = reservation_nr;

                    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There are not enough seats on the flight anymore, deleting reservation';
            END IF;
        END IF;
    END IF;
END//

delimiter ;




/*################################################################# Functions #################################################################*/

/* !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! calculateFreeSeats !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! */

delimiter //
CREATE FUNCTION calculateFreeSeats(in_flightnr int)
RETURNS int
BEGIN
    DECLARE nop int;
    DECLARE total_seats int DEFAULT 40;

    SET nop = (SELECT COUNT(*)
               FROM ticket t
               JOIN reservation r ON t.bookingnumber = r.reservationnumber
               WHERE r.flightnumber = in_flightnr AND r.paymentstatus = TRUE);

    RETURN total_seats - nop;
END;//
delimiter ;
/* !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! calculatePrice !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! */

delimiter //
CREATE FUNCTION calculatePrice(in_flightnr int)
RETURNS double
BEGIN

DECLARE wanted_ScheduleID int;
DECLARE wanted_routeID int;
DECLARE wanted_dayID int;
DECLARE wanted_year int;
DECLARE watnted_departuretime TIME;

DECLARE wanted_routePrice double;
DECLARE wanted_weekdayfactor double;
DECLARE wanted_profitfactor double;
DECLARE booked_pass double;
DECLARE seat_price double;
DECLARE ratio double;

/* make sure it is same in ws */
SET wanted_ScheduleID = (SELECT scheduleid FROM flight WHERE flightnumber = in_flightnr);

SELECT dayid INTO wanted_dayID FROM weeklyschedule WHERE scheduleid = wanted_ScheduleID;

SELECT departuretime INTO watnted_departuretime FROM weeklyschedule WHERE scheduleid = wanted_ScheduleID;

SELECT routeid INTO wanted_routeID FROM weeklyschedule WHERE dayid = wanted_dayID AND departuretime = watnted_departuretime AND scheduleid = wanted_ScheduleID;


SET wanted_year = (SELECT year FROM day WHERE dayid = wanted_dayID);

SELECT weekdayfactor INTO wanted_weekdayfactor FROM day WHERE dayid = wanted_dayID;

SELECT year INTO wanted_year FROM day WHERE dayid = wanted_dayID;

SET wanted_routePrice = (SELECT routeprice FROM factors WHERE routeid = wanted_routeID AND year = wanted_year);

SET wanted_profitfactor = (SELECT profitfactor FROM year WHERE currentyear = wanted_year);

SET booked_pass = 40 - calculateFreeSeats(in_flightnr);

SET ratio = (booked_pass + 1 )/40;

SET seat_price = wanted_routePrice * wanted_weekdayfactor * wanted_profitfactor * ratio;


RETURN seat_price;
END;//
delimiter ;


/*################################################################# Triggers #################################################################*/
 

delimiter //

CREATE TRIGGER ticketTrigger
AFTER INSERT ON booking
FOR EACH ROW
BEGIN
    DECLARE ticket_number int;
    DECLARE passenger_passport int;
    DECLARE total_passengers int;
    DECLARE counter int DEFAULT 0;

    /* Get the total number of passengers for the booking */
    SELECT COUNT(*) INTO total_passengers
    FROM reservs
    WHERE reservationnumber = NEW.bookingnumber;

    /* Loop through each passenger in the reservation and get the passport number*/
    WHILE counter < total_passengers DO
        -- 
        SELECT passportnumber INTO passenger_passport
        FROM reservs
        WHERE reservationnumber = NEW.bookingnumber
        LIMIT counter, 1;

        /* Generate a random ticket number then make sure it is uniqe*/
        SET ticket_number = CAST((RAND() * 1000000) AS int);


        WHILE (SELECT COUNT(*) FROM ticket WHERE ticketnumber = ticket_number) > 0 DO
            SET ticket_number = CAST((RAND() * 1000000) AS int);
        END WHILE;

        /* Insert the generated ticket number for the passenger */
        INSERT INTO ticket (passportnumber, bookingnumber, ticketnumber)
        VALUES (passenger_passport, NEW.bookingnumber, ticket_number);

        SET counter = counter + 1;
    END WHILE;
END//

delimiter ;

/*################################################################# VIEW #################################################################*/

CREATE VIEW allFlights AS
SELECT 
    dep_airport.airportname AS departure_city_name,
    arr_airport.airportname AS destination_city_name,
    ws.departuretime AS departure_time,
    d.dayname AS departure_day,
    f.weeknumber AS departure_week,
    d.year AS departure_year,
    calculateFreeSeats(f.flightnumber) AS nr_of_free_seats,
    calculatePrice(f.flightnumber) AS current_price_per_seat
FROM 
    flight f
JOIN 
    weeklyschedule ws ON f.scheduleid = ws.scheduleid
JOIN 
    day d ON ws.dayid = d.dayid
JOIN 
    route r ON ws.routeid = r.routeid
JOIN 
    airport dep_airport ON r.departurecitycode = dep_airport.airportcode
JOIN 
    airport arr_airport ON r.arrivalcitycode = arr_airport.airportcode;


    

/*################################################################# Question 8 #################################################################*/
/* 
a) A basic safety procedure is to Encrypt the credit card information with a strong algorithm, then make sure to pass the encryptions keys 
   securely.
   Another way is to replace the credit card numbers with tokens that can be mapped back to the original credit card number through a secure
   tokenization system.

b) The most prominent advantage is that the user has restricted access control to the tables. The user may call the stored procedures in the 
   database without knowing about the tables, and so isn’t able to change the set tables in the database. Stored procedures are somewhat faster 
   as well as the logic is performed on the server side, only the necessary data is sent back to the client. Finally, stored procedures ensure
   that updating said procedures can be done centrally in the database, which is less error prone than having multiple front-end procedures
   scattered about.
 */


/*################################################################# Question 9 #################################################################*/
/* 
a) I did.

b) We start the two transactions A and B in separate terminals, and type START TRANSACTION; in both. When we just write a reservation in A it
   does not show up in B. It will show up however, if we do a COMMIT; in A and B, then check the reservation table in B.

c) If we add a reservation in A and try to modify it in B the terminal in B will freeze. We assume that this is because the transaction in A hasn't 
   been committed yet, and there is some lock that forces B to wait until A has finished its transaction with a commit. This is confirmed by the
   fact that B will unfreeze once we do a COMMIT; in A. This is supported by the concept of isolation of transactions, as the transactions in A
   and B shouldn’t affect each other in mid-transaction.
 */


/*################################################################# Question 10 #################################################################*/
/* 
a) No, overbooking did not happen, because we have implimented an if-statment in addPayment (IF available_seats_check >= number_of_passengers_to_pay) 
   that prevents overbooking in case the number of passengers in a reservation is greater than the number of available seats in the flight, and
   one of the two bookings took place a little bit before the second one and already booked 21 seats.

b) Yes, that is if both bookings reached the if statment discribed in (a in addPayment at the same exact moment.

c) By adding SELECT sleep(5) right under (IF available_seats_check >= number_of_passengers_to_pay), overbooking accured because both bookings had
   enough time to pass the if-statment and add 21 passengers each. 

d) Because both the if-statment and the "SELECT sleep(5)" in our code are in addPayment, adding a "START TRANSACTION;" before the addPayment call
   in the testscript "Question10MakeBooking.sql" and a "COMMIT;" after the call seems to have solved the problem of overbooking even when we have
   "SELECT sleep(5)" in our code.
 */

/*############################################################## Secondary index case #############################################################*/

/* 
"flightnumber" would be a useful secondary index  in "reservation" because it is used frequently in addReservation to check the if a flight exist,
    and in checking for available seats on a flight, so adding "flightnumber" as a secondary index will make addResrvation and calculateFreeSeats
    fuction a bit faster. 
*/


/*############################################################## Changes in EER #############################################################*/

/* 
Dayid is now primary key in day. However, we are told that day is still a weak entity type.
The foreign key between reservation and contact we originally had in the contactphonenr column in the reservation table that refered to 
contactphonenr in the contact table. We were told to instead drop the contactphonenr column in the reservation table and add a contactpassportnr 
column in the same table that refers to the primary key of the contact table which we changed from the phonenr column to the passportnr column. 
 */



