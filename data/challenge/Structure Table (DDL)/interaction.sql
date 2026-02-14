-- public.interaction definition

-- Drop table

-- DROP TABLE public.interaction;

CREATE TABLE public.interaction (
	id varchar(50) NOT NULL,
	old_id int4 NULL,
	created_by varchar(50) NULL,
	created_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	updated_at timestamp(3) DEFAULT CURRENT_TIMESTAMP NOT NULL,
	"ref" varchar(8) DEFAULT ref(8) NOT NULL,
	suborder_id varchar(50) NULL,
	objective_id varchar(50) NOT NULL,
	customer_id varchar(50) NOT NULL,
	is_online bool DEFAULT false NOT NULL,
	status int2 DEFAULT 10 NOT NULL,
	"type" int2 DEFAULT 11 NOT NULL,
	installation_type int4 DEFAULT 1 NOT NULL,
	interaction_date date DEFAULT CURRENT_TIMESTAMP NOT NULL,
	notes text NULL,
	clinic_id varchar(50) NULL,
	room_id varchar(50) NULL,
	staff_id varchar(50) NULL,
	schedule_id varchar(50) NULL,
	cancel_reason text NULL,
	is_required_emr_fullfilled bool DEFAULT false NOT NULL,
	aligner_new_consultation_id varchar(50) NULL,
	aligner_imprint_id varchar(50) NULL,
	ss_encounter_id varchar(50) NULL,
	aligner_design_recall_id varchar(50) NULL,
	aligner_testfit_id varchar(50) NULL,
	aligner_fsv_id varchar(50) NULL,
	staff_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
	CONSTRAINT interaction_pkey PRIMARY KEY (id),
	CONSTRAINT interaction_clinic_id_fkey FOREIGN KEY (clinic_id) REFERENCES public.clinic(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT interaction_objective_id_fkey FOREIGN KEY (objective_id) REFERENCES public.interaction_objective(id) ON DELETE CASCADE ON UPDATE CASCADE,
	CONSTRAINT interaction_room_id_fkey FOREIGN KEY (room_id) REFERENCES public.room(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT interaction_schedule_id_fkey FOREIGN KEY (schedule_id) REFERENCES public.schedule(id) ON DELETE SET NULL ON UPDATE CASCADE,
	CONSTRAINT interaction_staff_id_fkey FOREIGN KEY (staff_id) REFERENCES public.staff(id) ON DELETE SET NULL ON UPDATE CASCADE
);
CREATE UNIQUE INDEX interaction_ref_key ON public.interaction USING btree (ref);
CREATE UNIQUE INDEX interaction_schedule_id_key ON public.interaction USING btree (schedule_id);