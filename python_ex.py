import pandas as pd


# The 2 tables have been separated as two CSV files
df = pd.read_csv("customer_courier_chat_messages.csv")
orders = pd.read_csv("Orders.csv")

# Makes sure that message_sent_time is interpreted as a datetime variable
df['message_sent_time'] = pd.to_datetime(df['message_sent_time'])

# ensure order_ids are treated as numbers and not strings
df['order_id']          = df['order_id'].astype(int)
orders['order_id']            = orders['order_id'].astype(int)



# Helper columns
df['is_courier']  = df['sender_app_type'].str.startswith('Courier')
df['is_customer'] = df['sender_app_type'].str.startswith('Customer')

# First message sender (Like the CTE in SQL)

# Sort by time, group by order id, get first row of the group and only get the order_id and is_customer column
first_msg = (
    df.sort_values('message_sent_time')
    .groupby('order_id', as_index=False)
    .first()[['order_id', 'is_customer']]
)

first_msg['first_message_by'] = first_msg['is_customer'].apply(
    lambda x: 'customer' if x else 'courier'
)

first_msg = first_msg[['order_id', 'first_message_by']]

df = df.merge(first_msg, on='order_id', how='left')

# Column to flag a reply
df['is_reply'] = (
    ((df['first_message_by'] == 'customer') & df['is_courier']) |
    ((df['first_message_by'] == 'courier')  & df['is_customer'])
)

# last order stage (simulating sub query)
last_order =  (df.sort_values('message_sent_time', ascending=False)
    .groupby('order_id', as_index=False)
    .first()[['order_id', 'order_stage']]
)
last_order["last_message_order_stage"] = last_order['order_stage']
last_order = last_order[['order_id', 'last_message_order_stage']]

# Aggregation (lambda functions use boolean columns from the original df)
agg = df.groupby(['order_id']).agg(
    first_courier_message    = ('message_sent_time', lambda x: x[df.loc[x.index, 'is_courier']].min()),
    first_customer_message   = ('message_sent_time', lambda x: x[df.loc[x.index, 'is_customer']].min()),
    num_messages_courier=('is_courier', 'sum'),
    num_messages_customer=('is_customer', 'sum'),
    conversation_started_at  = ('message_sent_time', 'min'),
    first_response_time      = ('message_sent_time', lambda x: x[df.loc[x.index, 'is_reply']].min()),
    last_message_time        = ('message_sent_time', 'max')

    ).reset_index()



agg['first_responsetime_delay_seconds'] = (
    agg['first_response_time'] - agg['conversation_started_at']
).dt.total_seconds().round()

agg = agg.merge(first_msg, on='order_id', how='left') # To get the first message by column
agg = agg.merge(last_order, on='order_id', how='left') # To get the last order stage column
agg = agg.merge(orders, on='order_id', how='left') # To get the city code column from orders table

# Final selection of columns order by order_id
customer_courier_conversations = (
    agg[[
        'order_id',
        'city_code',
        'first_courier_message',
        'first_customer_message',
        'num_messages_courier',
        'num_messages_customer',
        'first_message_by',
        'conversation_started_at',
        'first_responsetime_delay_seconds',
        'last_message_time',
        'last_message_order_stage'
    ]]
    .sort_values('order_id')
    .reset_index(drop=True)
)

# Print as string so the whole table prints on console
print(customer_courier_conversations.to_string())
