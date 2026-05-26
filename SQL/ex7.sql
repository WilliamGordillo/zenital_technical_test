WITH first_messages AS
(
SELECT order_id,
		from_id,
		to_id,
(JULIANDAY(message_sent_time)) * 86400 AS first_message
FROM

(SELECT order_id,
		from_id,
		to_id,
		message_sent_time,
	ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY message_sent_time ASC) AS rnk

FROM customer_courier_chat_messages )
WHERE rnk = 1),
reply AS (SELECT order_id,
		from_id,
		to_id,
(JULIANDAY(message_sent_time)) * 86400 AS second_message
FROM

(SELECT order_id,
		from_id,
		to_id,
		message_sent_time,
	ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY message_sent_time ASC) AS rnk_rep

FROM customer_courier_chat_messages )
WHERE rnk_rep != 1)



SELECT order_id ,
	ROUND(second_message - first_message,1) AS first_response_delay_seconds
	FROM
(SELECT f.*,
	r.second_message,
	ROW_NUMBER() OVER(PARTITION BY r.order_id ORDER BY second_message ASC) AS rnk
FROM 
first_messages f LEFT JOIN reply r 
ON f.order_id = r.order_id
AND f.from_id != r.from_id)
WHERE rnk = 1
