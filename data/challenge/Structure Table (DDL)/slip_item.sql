-- public.slip_item definition

-- Drop table

-- DROP TABLE public.slip_item;

CREATE TABLE public.slip_item (
	id varchar(50) NOT NULL,
	created_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	updated_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	seq serial4 NOT NULL,
	product_id varchar(50) NULL,
	planned_order_product_id varchar(50) NULL,
	title varchar(255) NOT NULL,
	thumbnail_url varchar(255) NULL,
	price int4 DEFAULT 0 NOT NULL,
	quantity int2 DEFAULT 0 NOT NULL,
	subtotal_price int4 DEFAULT 0 NOT NULL,
	discount int4 DEFAULT 0 NOT NULL,
	subtotal int4 DEFAULT 0 NOT NULL,
	slip_id varchar(50) NOT NULL,
	CONSTRAINT slip_item_pkey PRIMARY KEY (id),
	CONSTRAINT slip_item_slip_id_fkey FOREIGN KEY (slip_id) REFERENCES public.slip(id) ON DELETE CASCADE ON UPDATE CASCADE
);