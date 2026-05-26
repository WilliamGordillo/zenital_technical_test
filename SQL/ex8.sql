WITH first_senders AS (
    SELECT
        order_id,
        CASE
            WHEN sender_app_type LIKE 'Customer%' THEN 'Customer'
            ELSE 'Courier'
        END AS first_sender
    FROM customer_courier_chat_messages
    WHERE (order_id, message_sent_time) IN (
        SELECT order_id, MIN(message_sent_time)
        FROM customer_courier_chat_messages
        GROUP BY order_id
    )
)


SELECT m.order_id,
	   o.city_code,
	   MIN(CASE WHEN m.sender_app_type LIKE 'Courier%' 
        THEN m.message_sent_time END) AS first_courier_message,
	   MIN(CASE WHEN m.sender_app_type LIKE 'Customer%' 
        THEN m.message_sent_time END) AS first_customer_message,
	   SUM(CASE WHEN m.sender_app_type LIKE 'Courier%' 
        THEN 1 ELSE 0 END) AS num_messages_courier,
	   SUM(CASE WHEN m.sender_app_type LIKE 'Customer%' 
        THEN 1 ELSE 0 END) AS num_messages_customer,
	   CASE 
        WHEN MIN(CASE WHEN m.sender_app_type LIKE 'Customer%' 
                 THEN m.message_sent_time END) 
           < MIN(CASE WHEN m.sender_app_type LIKE 'Courier%'  
                 THEN m.message_sent_time END) 
        THEN 'customer'
        ELSE 'courier'
    END AS first_message_by,
	MIN(m.message_sent_time) AS conversation_started_at,
	 ROUND(
        (JULIANDAY(
            MIN(CASE
                WHEN m.sender_app_type NOT LIKE fs.first_sender || '%'
                THEN m.message_sent_time
            END)
        ) - JULIANDAY(MIN(m.message_sent_time))) * 86400
    ) AS first_responsetime_delay_seconds,
	MAX(m.message_sent_time) AS last_message_time,
	(SELECT order_stage 
     FROM customer_courier_chat_messages 
     WHERE order_id = m.order_id 
     ORDER BY message_sent_time DESC 
     LIMIT 1)                                               AS last_message_order_stage
	
	
	

	
	

FROM customer_courier_chat_messages m
JOIN orders o 
	ON m.order_id = o.order_id
LEFT JOIN first_senders fs ON m.order_id = fs.order_id
GROUP BY m.order_id