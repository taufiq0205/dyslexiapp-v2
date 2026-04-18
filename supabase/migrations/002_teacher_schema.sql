-- Phase 2: Full app schema

-- ── 1. Create all tables first ──────────────────────────────
CREATE TABLE IF NOT EXISTS public.classes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.class_students (
  class_id UUID NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  student_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  PRIMARY KEY (class_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.parent_children (
  parent_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  student_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  PRIMARY KEY (parent_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.word_lists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  difficulty_level INT NOT NULL DEFAULT 1 CHECK (difficulty_level BETWEEN 1 AND 5),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.words (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  word_list_id UUID NOT NULL REFERENCES public.word_lists(id) ON DELETE CASCADE,
  word TEXT NOT NULL,
  syllables TEXT[] NOT NULL DEFAULT '{}',
  image_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.assignments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id UUID NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  word_list_id UUID NOT NULL REFERENCES public.word_lists(id),
  activity_type TEXT NOT NULL CHECK (
    activity_type IN ('read_aloud', 'spell_check', 'word_match', 'sentence_build')
  ),
  due_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  assignment_id UUID NOT NULL REFERENCES public.assignments(id),
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ,
  score_percent INT CHECK (score_percent BETWEEN 0 AND 100)
);

CREATE TABLE IF NOT EXISTS public.session_responses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id UUID NOT NULL REFERENCES public.sessions(id) ON DELETE CASCADE,
  word_id UUID NOT NULL REFERENCES public.words(id),
  correct BOOLEAN NOT NULL,
  ai_hint TEXT,
  time_taken_ms INT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 2. Enable RLS on all tables ─────────────────────────────
ALTER TABLE public.classes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.class_students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_children ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.word_lists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.words ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.session_responses ENABLE ROW LEVEL SECURITY;

-- ── 3. Policies: classes ─────────────────────────────────────
DROP POLICY IF EXISTS "classes_teacher_all" ON public.classes;
CREATE POLICY "classes_teacher_all"
  ON public.classes FOR ALL
  USING (auth.uid() = teacher_id);

DROP POLICY IF EXISTS "classes_student_select" ON public.classes;
CREATE POLICY "classes_student_select"
  ON public.classes FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.class_students cs
      WHERE cs.class_id = id AND cs.student_id = auth.uid()
    )
  );

-- ── 4. Policies: class_students ──────────────────────────────
DROP POLICY IF EXISTS "class_students_teacher_all" ON public.class_students;
CREATE POLICY "class_students_teacher_all"
  ON public.class_students FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.classes c
      WHERE c.id = class_id AND c.teacher_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "class_students_student_select" ON public.class_students;
CREATE POLICY "class_students_student_select"
  ON public.class_students FOR SELECT
  USING (auth.uid() = student_id);

-- ── 5. Policies: parent_children ─────────────────────────────
DROP POLICY IF EXISTS "parent_children_parent_all" ON public.parent_children;
CREATE POLICY "parent_children_parent_all"
  ON public.parent_children FOR ALL
  USING (auth.uid() = parent_id);

DROP POLICY IF EXISTS "parent_children_student_select" ON public.parent_children;
CREATE POLICY "parent_children_student_select"
  ON public.parent_children FOR SELECT
  USING (auth.uid() = student_id);

-- ── 6. Policies: word_lists ──────────────────────────────────
DROP POLICY IF EXISTS "word_lists_teacher_all" ON public.word_lists;
CREATE POLICY "word_lists_teacher_all"
  ON public.word_lists FOR ALL
  USING (auth.uid() = teacher_id);

DROP POLICY IF EXISTS "word_lists_student_parent_select" ON public.word_lists;
CREATE POLICY "word_lists_student_parent_select"
  ON public.word_lists FOR SELECT
  USING (auth.role() IN ('authenticated'));

-- ── 7. Policies: words ───────────────────────────────────────
DROP POLICY IF EXISTS "words_teacher_all" ON public.words;
CREATE POLICY "words_teacher_all"
  ON public.words FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.word_lists wl
      WHERE wl.id = word_list_id AND wl.teacher_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "words_authenticated_select" ON public.words;
CREATE POLICY "words_authenticated_select"
  ON public.words FOR SELECT
  USING (auth.role() = 'authenticated');

-- ── 8. Policies: assignments ─────────────────────────────────
DROP POLICY IF EXISTS "assignments_teacher_all" ON public.assignments;
CREATE POLICY "assignments_teacher_all"
  ON public.assignments FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.classes c
      WHERE c.id = class_id AND c.teacher_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "assignments_student_select" ON public.assignments;
CREATE POLICY "assignments_student_select"
  ON public.assignments FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.class_students cs
      WHERE cs.class_id = assignments.class_id AND cs.student_id = auth.uid()
    )
  );

-- ── 9. Policies: sessions ────────────────────────────────────
DROP POLICY IF EXISTS "sessions_student_all" ON public.sessions;
CREATE POLICY "sessions_student_all"
  ON public.sessions FOR ALL
  USING (auth.uid() = student_id);

DROP POLICY IF EXISTS "sessions_teacher_select" ON public.sessions;
CREATE POLICY "sessions_teacher_select"
  ON public.sessions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.assignments a
      JOIN public.classes c ON c.id = a.class_id
      WHERE a.id = sessions.assignment_id AND c.teacher_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "sessions_parent_select" ON public.sessions;
CREATE POLICY "sessions_parent_select"
  ON public.sessions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.parent_children pc
      WHERE pc.student_id = sessions.student_id AND pc.parent_id = auth.uid()
    )
  );

-- ── 10. Policies: session_responses ─────────────────────────
DROP POLICY IF EXISTS "session_responses_student_all" ON public.session_responses;
CREATE POLICY "session_responses_student_all"
  ON public.session_responses FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.sessions s
      WHERE s.id = session_id AND s.student_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "session_responses_teacher_select" ON public.session_responses;
CREATE POLICY "session_responses_teacher_select"
  ON public.session_responses FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.sessions s
      JOIN public.assignments a ON a.id = s.assignment_id
      JOIN public.classes c ON c.id = a.class_id
      WHERE s.id = session_id AND c.teacher_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "session_responses_parent_select" ON public.session_responses;
CREATE POLICY "session_responses_parent_select"
  ON public.session_responses FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.sessions s
      JOIN public.parent_children pc ON pc.student_id = s.student_id
      WHERE s.id = session_id AND pc.parent_id = auth.uid()
    )
  );
