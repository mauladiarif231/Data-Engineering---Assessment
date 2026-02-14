-- public.customer definition

-- Drop table

-- DROP TABLE public.customer;

CREATE TABLE public.customer (
	id varchar(50) NOT NULL,
	"ref" varchar(8) DEFAULT ref(8) NOT NULL,
	created_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	updated_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	last_visit_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NULL,
	deleted_at timestamp(3) NULL,
	region_id varchar(50) NULL,
	avatar_asset_id varchar(50) NULL,
	name varchar(150) NOT NULL,
	phone varchar(16) NOT NULL,
	email varchar(150) NULL,
	gender public.customer_gender DEFAULT 'MALE'::customer_gender NOT NULL,
	birthdate date NOT NULL,
	notes text NULL,
	company varchar(150) NULL,
	address text NOT NULL,
	additional_info text NULL,
	postcode bpchar(5) NULL,
	old_id int4 NULL,
	phone_alt varchar(16) NULL,
	identifier_no varchar(16) NULL,
	ss_patient_id varchar(50) NULL,
	satusehat_consent_status int2 DEFAULT 2 NOT NULL,
	identifier_type int2 NULL,
	jurnal_contact_id varchar(50) NULL,
	alias varchar(100) NULL,
	created_by_partner_id varchar(50) NULL,
	satusehat_consent_settled_by varchar(50) NULL,
	satusehat_consent_clinic_id varchar(50) NULL,
	partner_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
	old_be_id int4 NULL,
	is_doctor_recommended_for_ads bool NULL,
	is_patched bool DEFAULT false NOT NULL,
	CONSTRAINT customer_pkey PRIMARY KEY (id)
);
CREATE UNIQUE INDEX customer_old_be_id_key ON public.customer USING btree (old_be_id);
CREATE UNIQUE INDEX customer_old_id_key ON public.customer USING btree (old_id);
CREATE UNIQUE INDEX customer_phone_key ON public.customer USING btree (phone);
CREATE UNIQUE INDEX customer_ref_key ON public.customer USING btree (ref);