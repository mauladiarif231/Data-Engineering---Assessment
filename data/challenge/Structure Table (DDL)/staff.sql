-- public.staff definition

-- Drop table

-- DROP TABLE public.staff;

CREATE TABLE public.staff (
	id varchar(50) NOT NULL,
	created_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	updated_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	avatar_asset_id varchar(50) NULL,
	user_id varchar(50) NULL,
	"name" varchar(150) NOT NULL,
	academic_title varchar(50) NULL,
	academic_degree varchar(50) NULL,
	notes text NULL,
	"group" public.staff_group DEFAULT 'DOCTOR'::staff_group NOT NULL,
	birthdate date NOT NULL,
	gender public.staff_gender DEFAULT 'MALE'::staff_gender NOT NULL,
	medical_address_id varchar(50) NULL,
	ss_practitioner_id varchar(50) NULL,
	resident_id_no varchar(16) NULL,
	CONSTRAINT staff_pkey PRIMARY KEY (id),
	CONSTRAINT staff_medical_address_id_fkey FOREIGN KEY (medical_address_id) REFERENCES public.medical_address(id) ON DELETE SET NULL ON UPDATE CASCADE
);
CREATE UNIQUE INDEX staff_medical_address_id_key ON public.staff USING btree (medical_address_id);
CREATE UNIQUE INDEX staff_ss_practitioner_id_key ON public.staff USING btree (ss_practitioner_id);
CREATE UNIQUE INDEX staff_user_id_key ON public.staff USING btree (user_id);