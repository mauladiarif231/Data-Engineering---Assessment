-- public.order_item definition

-- Drop table

-- DROP TABLE public.order_item;

CREATE TABLE public.order_item (
	id varchar(50) NOT NULL,
	created_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	updated_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	seq serial4 NOT NULL,
	title varchar(255) NOT NULL,
	thumbnail_url varchar(255) NULL,
	is_collection bool DEFAULT false NOT NULL,
	"cost" int4 DEFAULT 0 NOT NULL,
	price int4 DEFAULT 0 NOT NULL,
	discount int4 DEFAULT 0 NOT NULL,
	quantity int2 DEFAULT 0 NOT NULL,
	subtotal_cost int4 DEFAULT 0 NOT NULL,
	subtotal_price int4 DEFAULT 0 NOT NULL,
	subtotal_discount int4 DEFAULT 0 NOT NULL,
	subtotal int4 DEFAULT 0 NOT NULL,
	refunded_quantity int2 DEFAULT 0 NOT NULL,
	doctor_commision bool DEFAULT true NOT NULL,
	doctor_commision_reason text NULL,
	order_id varchar(50) NOT NULL,
	suborder_id varchar(50) NULL,
	implant_order_id varchar(50) NULL,
	aligner_order_id varchar(50) NULL,
	planned_order_id varchar(50) NULL,
	planned_order_item_id varchar(50) NULL,
	planned_order_product_id varchar(50) NULL,
	product_id varchar(50) NULL,
	final_subtotal_price int4 DEFAULT 0 NOT NULL,
	internal_voucher_discount int4 DEFAULT 0 NOT NULL,
	voucher_discount int4 DEFAULT 0 NOT NULL,
	customer_voucher_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
	CONSTRAINT order_item_pkey PRIMARY KEY (id),
	CONSTRAINT order_item_aligner_order_id_fkey FOREIGN KEY (aligner_order_id) REFERENCES public.aligner_order(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT order_item_implant_order_id_fkey FOREIGN KEY (implant_order_id) REFERENCES public.implant_order(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT order_item_order_id_fkey FOREIGN KEY (order_id) REFERENCES public."order"(id) ON DELETE CASCADE ON UPDATE CASCADE,
	CONSTRAINT order_item_planned_order_id_fkey FOREIGN KEY (planned_order_id) REFERENCES public.planned_order(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT order_item_planned_order_item_id_fkey FOREIGN KEY (planned_order_item_id) REFERENCES public.planned_order_item(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT order_item_planned_order_product_id_fkey FOREIGN KEY (planned_order_product_id) REFERENCES public.planned_order_product(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT order_item_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT order_item_suborder_id_fkey FOREIGN KEY (suborder_id) REFERENCES public.suborder(id) ON DELETE SET NULL ON UPDATE CASCADE
);