create database retail_supply_chain;
--creating warehouses table
create table warehouses(
warehouse_id varchar(10) primary key,
warehouse_name varchar(100) not null,
city varchar(50),
warehouse_type varchar(20),
storage_capacity_units int,
region varchar(20),
opened_date date
);


--creating suppliers table
create table suppliers(
supplier_id varchar(10) primary key,
supplier_name varchar(100) not null,
city varchar(50),
supplier_category varchar(20),
reliabilty_rating decimal(3,2),
contract_since date
);


--creating staff table
create table staff(
staff_id varchar(10) primary key,
staff_name varchar(100) not null,
hire_date date,
rating decimal(3,2),
employment_type varchar(20),
is_active varchar(3)
);


--creating vehicles table
create table vehicles(
vehicle_id varchar(10) primary key,
vehicle_type varchar(20),
fuel_type varchar(20),
max_payload_kg decimal(8,2),
depot_warehouse_id varchar(10),
last_service_date date,
is_active varchar(3),
constraint fk_vehicle_warehouse
foreign key (depot_warehouse_id)
references warehouses(warehouse_id)
);


--creating purchase_orders table
create table purchase_orders(
po_id varchar(20) primary key,
warehouse_id varchar(10) not null,
supplier_id varchar(10) not null,
order_date date,
product_category varchar(30),
order_priority varchar(10),
quantity_ordered int,
total_cost decimal(12,2),

constraint fk_po_warehouses
foreign key (warehouse_id)
references warehouses(warehouse_id),

constraint fk_po_supplier
foreign key (supplier_id)
references suppliers(supplier_id)

);


--creating shipments table
create table shipments(
shipment_id varchar(20) primary key,
po_id varchar(20) not null,
staff_id varchar(10) not null,
vehicle_id varchar(10) not null,
dispatch_date date,
arrival_date date,
status varchar(20),
shipment_attempt smallint ,
distance_km decimal(6,2),
transit_duration_hrs int,

constraint fk_shipment_po
foreign key (po_id)
references purchase_orders(po_id),

constraint fk_shipment_staff
foreign key (staff_id)
references staff(staff_id),

constraint fk_shipment_vehicle
foreign key (vehicle_id)
references vehicles(vehicle_id)
);

select count(*) from warehouses;
select count(*) from suppliers;
select count(*) from vehicles;
select count(*) from purchase_orders;
select count(*) from shipments;
select count(*) from staff;


--1. What is the total number of warehouses?
select count(warehouse_id) as total_warehouses_count from warehouses;

--2. What is the total number of purchase orders?
select count(po_id) as total_purchase_orders from purchase_orders;

--3. What is the total number of shipments?
select count(shipment_id) as total_shipments_count from shipments;

--4. What are the different product categories ordered?
select distinct product_category from purchase_orders;

--5. How many staff members are currently active?
select count(*) from staff where is_active='Yes';

--6. What are the different vehicle types in the fleet?
select distinct vehicle_type from vehicles;

--7. What is the total cost of all purchase orders?
select sum(total_cost) as  sum_total_cost from purchase_orders;

--8. What is the average quantity ordered per purchase order?
select avg(quantity_ordered) as avg_quantity from purchase_orders;



--Sprint 4: Objective-Based Analysis
--4.1 Understand Purchase Order Demand

--1)How do purchase order volume (COUNT), total units ordered, and total spend (SUM(total_cost)) break down across supplier categories and order priorities?
--demand by supplier categoey and order priorities

--here we can observe that when we group the supplier_category and order_priority , the po is more for bulk, then standard and urgent and also the manufacturer has highest po

select s.supplier_category,
po.order_priority,
count(*) as po_count,
sum(po.quantity_ordered) as total_units,
round(sum(po.total_cost),2) as total_cost,
round(avg(total_cost),2)as avg_total_cost
from purchase_orders po
join suppliers s
on po.supplier_id=s.supplier_id
group by s.supplier_category,po.order_priority
order by total_cost desc;


--2)Which product categories drive the highest financial spend versus the highest order frequency and unit volume?

--when we see the highest financial spend then electronics tops that followed by furniture , home and kitchen ,apparel , grocery, personal care, stationery
select 
product_category,
count(*) as po_count,
sum(quantity_ordered) as total_units,
round(sum(total_cost),2) as total_cost,
round(avg(total_cost),2)as avg_order_cost
from purchase_orders 
group by product_category
order by total_cost desc;


--when we see for highest order frequency and unit volume then the standings are grocery , apparel, electronics , home and kitchen , personal care , stationery, furniture 
select 
product_category,
count(*) as po_count,
sum(quantity_ordered) as total_units,
round(sum(total_cost),2) as total_cost,
round(avg(total_cost),2)as avg_order_cost
from purchase_orders 
group by product_category
order by po_count desc;


--3)How have purchase order count, units, and spend evolved month over month?
with spending_month_wise as(
select
extract (month from order_date ) as order_month,
count(*) as po_count,
round(sum(quantity_ordered),2) as total_units,
round(sum(total_cost),2) as total_cost_sum
from purchase_orders
group by order_month
)

select *,total_cost_sum-lag(total_cost_sum) over(order by order_month) as difference_between_months from spending_month_wise;


--here we have calculated the total_cost in a month and also compared between two consecutive months


--4)Who are the top 10 suppliers by total order spend, and how do their reliability ratings compare?
select 
s.supplier_id,
s.supplier_name,
s.supplier_category,
s.reliabilty_rating,
round(sum(po.total_cost),2)as total_cost,
round(100*sum(po.total_cost)/sum(sum(po.total_cost))over(),2) as percentage_total
from purchase_orders po
join suppliers s 
on po.supplier_id=s.supplier_id
group by s.supplier_id,s.supplier_name,s.supplier_category,s.reliabilty_rating
order by total_cost desc
limit 10;

--we have calculated the top 10 suppliers and we can observe that their rating are between 3-4.5


--How does product category demand distribute within each order priority tier?

select
order_priority,
product_category,
count(*) as po_count,
sum(total_cost) as sum_total_cost
from purchase_orders
group by order_priority,product_category
order by order_priority,sum_total_cost desc;

-- standard has the highest distribution ,next we have bulk and at last we have urgent



--4.2 Understand Warehouse Ordering Behaviour

--1)Which regions and warehouse types account for the highest purchase order counts and total order costs?
select 
w.region,
w.warehouse_type,
count(distinct w.warehouse_id) as warehouse_count,
count(po.po_id) as po_count,
round(sum(po.total_cost),2) as total_cost
from warehouses w
left join purchase_orders po
on w.warehouse_id=po.warehouse_id
group by w.region,w.warehouse_type
order by total_cost desc;

-- the south region leads the procurement ,then north, central and west, whereas east has only 2 warehouses

--2)Which individual warehouses rank highest and lowest in order volume and total procurement spend?
create view warehouse_details as
(
select 
w.warehouse_id,
w.warehouse_name,
count(po.po_id) as po_count,
round(sum(po.quantity_ordered),2) as total_units,
round(sum(po.total_cost),2) as total_procurement_spend
from warehouses w
left join purchase_orders po
on w.warehouse_id=po.warehouse_id
group by w.warehouse_id,w.warehouse_name
);
--warehouse with max total_units
select * from warehouse_details order by total_units desc limit 1;

--warehouse with min total_units
select * from warehouse_details order by total_units  limit 1;
--warehouse with max total_procurement_spend
select * from warehouse_details order by total_procurement_spend desc  limit 1;

--warehouse with min total_procurement_spend
select * from warehouse_details order by total_units  limit 1;

--from these we can understand that warehouse id W011 has the lowest in order volume and total procurement spend whereas W027 has the highest in order volume and total procurement spend

--3)How do annual ordering counts and costs vary by warehouse type over time?

select 
extract (year from order_date) as order_year,
w.warehouse_type,
count(po.po_id) as po_count,
round(sum(po.total_cost),2) as total_cost
from purchase_orders po
join warehouses w on po.warehouse_id = w.warehouse_id
group by extract (year from order_date) ,w.warehouse_type
order by order_year, total_cost desc;

--local and regional warehouse type constitutes for most of the total_cost whereas it is less for distribution center

--How does cumulative ordered quantity compare to each warehouse's storage capacity (storage_capacity_units)?

select 
w.warehouse_id,
w.warehouse_name,
w.warehouse_type,
w.storage_capacity_units,
count(po.po_id) as po_count,
coalesce(sum(po.quantity_ordered), 0) as total_units_ordered,
round(1.0*sum(po.quantity_ordered)/ nullif(w.storage_capacity_units,0),2) as units_to_capacity_ratio
from warehouses w
left join purchase_orders po 
on w.warehouse_id = po.warehouse_id
group by w.warehouse_id, w.warehouse_name, w.warehouse_type, w.storage_capacity_units
order by units_to_capacity_ratio desc;

--northpeak hyderabad distribution warehouse leads all the facilities  with 383 po then W0006 Mumbai dc with 312 po and W0001 Kochi dc
--W014 Vishakapatnam is lowest with 87 pos and W011 Mumbail local with 80 po have the lowest spend

--5)What are the quarter-over-quarter cost growth rates for each warehouse?
with quarterly_wh as(
select 
warehouse_id,
extract(quarter from order_date) as order_quarter,
sum(total_cost) as qtr_cost
from purchase_orders
group by warehouse_id,extract(quarter from order_date)
)
select qw.warehouse_id ,
w.warehouse_name,
qw.order_quarter,
round(qw.qtr_cost,2) as qtr_cost,
round(lag(qw.qtr_cost) over(partition by qw.warehouse_id order by qw.order_quarter),2 ) as qtq_pct_change
from quarterly_wh qw
left join warehouses w on qw.warehouse_id = w.warehouse_id
order by qw.warehouse_id, qw.order_quarter;


--4.3 Evaluate Shipment Performance

--1)What is the overall breakdown of shipment statuses, and how do mean transit durations compare across statuses?
--shipment status distribution and transit duration metrics
select 
status,
count(*) as shipment_count,
round(100.0*count(*)/sum(count(*)) over (),2) as pct_shipments,
round(avg(transit_duration_hrs),2) as avg_transit_hrs,
min(transit_duration_hrs) as min_transit_hrs,
max(transit_duration_hrs) as max_transit_hrs
from shipments
group by status 
order by status;

--63.55 % of po are delivered , around 16% are damaged and 16% are delayed and the rest 3.4 % is in transit
-- the min time for transit is 1 hr for all status
-- it varies for max transit hrs

--2)How do shipment status rates vary by supplier category and order priority?
select 
s.supplier_category,
po.order_priority,
count(sh.shipment_id) as total_shipment,
round(100.0*count(*) filter (where sh.status='Damaged')/count(*) ,2) as damaged_pct,
round(100.0*count(*) filter (where sh.status='Delayed')/count(*) ,2) as delayed_pct,
round(100.0*count(*) filter (where sh.status='Delivered')/count(*) ,2) as delivered_pct,
round(100.0*count(*) filter (where sh.status='In-Transit')/count(*) ,2) as In_Transit_pct
from shipments sh
join purchase_orders po
on sh.po_id=po.po_id
join suppliers s
on po.supplier_id = s.supplier_id
group by s.supplier_category,po.order_priority
order by total_shipment desc;

--3)Which warehouses handle the largest shipment volumes, and which suffer the highest combined Delayed + Damaged rates?
select
w.warehouse_id,
w.warehouse_name,
w.region,
count(sh.shipment_id) as total_shipments,
round(100.0*count(*) filter (where sh.status='Delivered')/ count(*) ,2) as delivered_pct,
round(100.0*count(*) filter ( where sh.status in ('Delayed','Damaged')) / count(*) ,2) as delayed_damaged_pct,
round( avg(transit_duration_hrs) ,2) as avg_transit_duration_hrs
from shipments sh
join purchase_orders po 
on sh.po_id=po.po_id
join warehouses w
on po.warehouse_id=w.warehouse_id
group by w.warehouse_id,w.warehouse_name,w.region
order by total_shipments desc;

--for all the warehouses the delivered_pct is lying between around 59-70 %
-- The damaged/delayed pct is around 25-40%



--4)How do transit duration and shipment outcomes change across distance brackets?

select 
case
	when distance_km < 500 then '<500 km'
	when distance_km <1000 then '500-999 km'
	when distance_km <1500 then '1000-1499 km'
	else '1500+ km '
end as distance_band,
count(*) as shipment_count,
round(avg(transit_duration_hrs),2) as avg_transit_duration_hrs,
round( 100.0*count(*) filter (where status='Delivered')/count(*) ,2) as deleivered_pct,
round( 100.0*count(*) filter (where status='Delayed')/count(*) ,2) as delayed_pct,
round( 100.0*count(*) filter (where status='Damaged')/count(*) ,2) as damaged_pct
from shipments 
group by distance_band
order by min(distance_km);

--it does not matter if it is a small/long trip the delivered pct is at 63-65% steadily and very less pct is for delayed and damaged around 14-16% each


--How have delivery and problem rates trended month over month?
select 
extract (month from dispatch_date) as dispatch_month,
count(*) as total_shipments,
round( 100.0*count(*) filter (where status ='Delivered') /count(*) ,2) as delivered_pct,
round(100.0*count(*) filter ( where status in ('Delayed','Damaged')) / count(*) ,2) as delayed_damaged_pct,
round( avg(transit_duration_hrs) ,2) as avg_transit_duration_hrs
from shipments 
group by extract (month from dispatch_date)
order by dispatch_month;

-- we can observe that throught the months the delivered pct lies in the range of 60-65 % , and the rest is among the damage and delayed pct (roughly around 30-35 %)


--4.4 Understand Staff and Vehicle Performance

--1)How do shipment workload, delivery rate, and transit duration compare across employment types (Full-time, Contract, Part-time)?
select 
st.employment_type,
count(distinct st.staff_id) as staff_count,
count(sh.shipment_id) as total_shipments,
round(count(sh.shipment_id)/ nullif(count(distinct st.staff_id),0),2) as shipments_per_staff,
round(100.0* count(*) filter (where sh.status='Delivered')/count(sh.shipment_id)) as delivered_pct,
round(100.0* count(*) filter (where sh.status='Damaged')/count(sh.shipment_id)) as damaged_pct,
round(100.0* count(*) filter (where sh.status='Delayed')/count(sh.shipment_id)) as delayed_pct,
round(avg(transit_duration_hrs),2) as avg_transit_hrs
from staff st
left join shipments sh
on st.staff_id = sh.staff_id
group by st.employment_type
order by total_shipments desc;

--there are around 80 fulltime , 27 contract, 13 part time where shipment per staff is 48
--the delivered pct for all employment types is around 62-64% and 16-18 % each of delayed/damaged pct 


--2)Which individual staff members handle the highest shipment volumes, and how do their delivery rates and ratings align?
select 
st.staff_id,
st.staff_name,
st.rating,
st.employment_type,
count(sh.shipment_id) as total_shipments,
round(100.0 * count(*) filter ( where sh.status ='Delivered') /count(*),2) as delivered_pct,
round(avg(sh.transit_duration_hrs),2) as avg_transit_hrs
from staff st
join shipments sh on st.staff_id = sh.staff_id
group by st.staff_id, st.staff_name, st.employment_type, st.is_active, st.rating
order by total_shipments desc
limit 15;

--from this we can see the top 15 employees with the highest delivered pcts where E042 staff_id has the highest shipments 66 with delivered pct of 62.12

--3)How do utilization, distance, transit time, and shipment outcomes compare across vehicle types?
select
v.vehicle_type,
count(distinct v.vehicle_id) as vehicle_count,
count(sh.shipment_id) as total_shipments,
round(avg(distance_km),2) as avg_distance_km,
round(avg(transit_duration_hrs),2) as avg_transit_duration_hrs,
round( 100.0*count(*) filter (where status='Delivered')/count(*) ,2) as deleivered_pct,
round( 100.0*count(*) filter (where status='Delayed')/count(*) ,2) as delayed_pct,
round( 100.0*count(*) filter (where status='Damaged')/count(*) ,2) as damaged_pct
from vehicles v
join shipments sh 
on v.vehicle_id = sh.vehicle_id
group by v.vehicle_type
order by total_shipments desc;

--there are 27 mini trucks and it leads the shipments with 1739 which is the max of all, then the trailer, container truck , refrigerated truck


--4)Are inactive staff or vehicles (is_active = 'No') present in historical shipment assignments?
select 
'Staff' as resource_type,
is_active,
count(distinct st.staff_id) as distinct_records,
count(sh.shipment_id) as shipment_assignments,
round(100.0 * count(*) filter ( where  sh.status='Delivered') / count(sh.shipment_id),2) as delivered_pct
from staff st
left join shipments sh
on st.staff_id=sh.staff_id
group by is_active
union all
select 
'Vehicle' as resource_type,
is_active,
count(distinct v.vehicle_id) as distinct_records,
count(sh.shipment_id) as shipment_assignments,
round(100.0 * count(*) filter ( where  sh.status='Delivered') / count(sh.shipment_id),2) as delivered_pct
from vehicles v
left join shipments sh
on v.vehicle_id=sh.vehicle_id
group by is_active
order by resource_type, is_active desc;

-- 15 inactve staff and 7 inactive vehicles appear to be working so the active status should be yes instead of no for that particular staff and vehicles

--5)Which individual vehicles are most heavily utilized, and how do their delivery rates compare?
select 
v.vehicle_id,
v.vehicle_type,
count(sh.shipment_id) as total_shipments,
round(100.0 * count(*) filter (where sh.status='Delivered') /count(*),2) as delivered_pct
from vehicles v
left join shipments sh
on v.vehicle_id=sh.vehicle_id
group by v.vehicle_id,v.vehicle_type
order by total_shipments desc
limit 10;

--V060,V018,V069 the first three spots belong to mini truck then trailer ,but in the top 10 most utilized vehicles have aorund 70-80 total shipments 
--highest delivered pct is for v001 which is 73.97


--4.5 Identify Shipment Problems

--How do shipment outcomes compare between Attempt 1 and Attempt 2 (shipment_attempt)?
select 
shipment_attempt,
count(*) as total_shipments,
count(*) filter (where status = 'Delivered' ) as delivered_count,
count(*) filter (where status = 'Damaged' ) as damaged_count,
count(*) filter (where status = 'Delayed' ) as delayed_count,
count(*) filter (where status = 'In-Transit' ) as in_transit_count,
round(100.0*count(*) filter ( where status in ('Damaged','Delayed')) /count(*),2) as damaged_delayed_pct
from shipments
group by shipment_attempt
order by shipment_attempt;

--In shipment attempt 1 , out of 4570 only 2780 were delivered  and in shipment attempt 2 out of 1050 only 906 were delivered
--there is a 37.33 pct of damage/delivery 


--2) Which warehouses and supplier categories experience the highest problem rates (Damaged + Delayed)?
select
w.warehouse_id,
w.warehouse_name,
s.supplier_category,
count(sh.shipment_id) as total_shipments,
count(*) filter ( where sh.status in ('Damaged','Delayed')) as problem_shipments,
round ( 100.0* count(*) filter (where sh.status in ('Damaged','Delayed'))/count(*),2) as problem_rate_pct
from shipments sh
join purchase_orders po on sh.po_id = po.po_id
join warehouses w on po.warehouse_id = w.warehouse_id
join suppliers s on po.supplier_id = s.supplier_id
group by w.warehouse_id, w.warehouse_name, s.supplier_category
having count(sh.shipment_id) >= 20
order by problem_rate_pct DESC, problem_shipments DESC;

--W017 and W023 have the highest problem_rate_pct which is 50% that is half the shipments have problem with them


--For the 1,050 multi-attempt purchase orders, how often did Attempt 2 successfully recover a Delayed or Damaged Attempt 1?
with paired_attempts as (
select
po_id,
max(case when shipment_attempt = 1 then status end) as attempt_1_status,
max(case when shipment_attempt = 2 then status end) as attempt_2_status
from shipments
group by po_id
having max(shipment_attempt) = 2
)
select
attempt_1_status,
attempt_2_status,
count(*) as po_count,
round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_of_multi_attempt_pos
from paired_attempts
group by attempt_1_status, attempt_2_status
order by po_count desc;

--attempt 2 which are delayed and damaged have maximum delivered with 43% turnover


--How many purchase orders have no shipment records yet, and how are they distributed by priority and value?
select
    po.order_priority,
    count(*) as unshipped_po_count,
    round(SUM(po.total_cost), 2) as unshipped_value,
    min(po.order_date) as earliest_order_date,
    max(po.order_date) as latest_order_date
from purchase_orders po
left join shipments sh on po.po_id = sh.po_id
where sh.po_id is null
group by po.order_priority
order by unshipped_po_count desc;

-- standard order_priority has the highest unshipped records that is 135 which has a value 54516644.92,but bulk which has 66 order_priority has highet values 146214436.29 and at lastt there is urgent

