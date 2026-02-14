-- public.slip definition

-- Drop table

-- DROP TABLE public.slip;

CREATE TABLE public.slip (
	id varchar(50) NOT NULL,
	created_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	updated_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	order_id varchar(50) NULL,
	doctor_id varchar(50) NOT NULL,
	slip_date date DEFAULT CURRENT_TIMESTAMP NOT NULL,
	"ref" varchar(8) DEFAULT ref(8) NOT NULL,
	notes text NULL,
	product_count int2 DEFAULT 0 NOT NULL,
	discount int4 DEFAULT 0 NOT NULL,
	subtotal int4 DEFAULT 0 NOT NULL,
	total int4 DEFAULT 0 NOT NULL,
	status public.slip_status DEFAULT 'NEW'::slip_status NOT NULL,
	interaction_id varchar(50) NOT NULL,
	ss_procedure_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
	CONSTRAINT slip_pkey PRIMARY KEY (id),
	CONSTRAINT slip_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interaction(id) ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE UNIQUE INDEX slip_interaction_id_key ON public.slip USING btree (interaction_id);
CREATE UNIQUE INDEX slip_ref_key ON public.slip USING btree (ref);