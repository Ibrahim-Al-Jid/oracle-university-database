TRUNCATE warnings,examresults,register,audittrail,students,courses,professors RESTART IDENTITY CASCADE;
INSERT INTO professors VALUES (1,'Dr. Ahmed','DS'),(2,'Dr. Elsayed','RSE');
INSERT INTO courses VALUES (101,'Databases',1,3,NULL),(102,'Adv Databases',1,3,101),(103,'AI',2,3,NULL),(104,'Networks',2,3,NULL),(105,'OS',2,3,NULL);
INSERT INTO students(id,name) VALUES (1,'Omnya'),(2,'Yasmin'),(3,'Mohamed'),(4,'Ibrahim'),(5,'Bebars');
INSERT INTO register VALUES (1,1,101),(2,2,101),(3,3,103),(4,4,101),(5,5,103);
