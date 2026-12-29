'use client';
import { useEffect, useState } from 'react';
import Link from 'next/link';
import { supabase } from '@/lib/supabase';

// بيانات وهمية للعرض فقط
const PROFS = ['د. أحمد (مثال)', 'د. سعد (مثال)', 'د. خالد (مثال)', 'د. ناصر (مثال)', 'د. فهد (مثال)'];
const CRITERIA = ['الشرح', 'العدل في الدرجات', 'التعامل'];
const PROS = ['شرحه واضح', 'متعاون مع الطلاب', 'أمثلة عملية', 'منظم'];
const CONS = ['الواجبات كثيرة', 'الاختبارات طويلة', 'يتأخر في رصد الدرجات', 'سريع في الشرح'];
const DATA = Array.from({ length: 100 }, (_, i) => ({
  id: i + 1,
  prof: i % 5,
  scores: CRITERIA.map((_, k) => 1 + ((i * (k + 3) + (i % 5) * (k + 1) + Math.floor(i / 7)) % 5)),
  pro: PROS[(i + Math.floor(i / 5)) % 4],
  con: CONS[(i + Math.floor(i / 9)) % 4],
}));
type Row = (typeof DATA)[number];
const mean = (a: number[]) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0);
const score = (r: Row) => mean(r.scores);
const TABS = ['داش بورد', 'سورفي', 'فيد باك اكسبلورر', 'الإعدادات'];

function Bar({ label, value, max, text }: { label: string; value: number; max: number; text: string }) {
  return (
    <div style={{ display: 'grid', gridTemplateColumns: '130px 1fr 50px', gap: 8, alignItems: 'center', margin: '8px 0' }}>
      <span>{label}</span>
      <span style={{ background: '#e8efeb', borderRadius: 6 }}>
        <span style={{ display: 'block', height: 14, borderRadius: 6, background: '#186a53', width: `${(value / max) * 100}%` }} />
      </span>
      <b>{text}</b>
    </div>
  );
}

export default function AdminDashboard() {
  const [access, setAccess] = useState<'loading' | 'ok' | 'demo' | 'denied'>('loading');
  const [tab, setTab] = useState(0);
  const [prof, setProf] = useState(-1);
  const [query, setQuery] = useState('');
  const [minCount, setMinCount] = useState(5);
  const [open, setOpen] = useState(true);

  useEffect(() => {
    (async () => {
      // بدون Supabase: عرض تجريبي في وضع التطوير فقط
      if (!supabase) return setAccess(process.env.NODE_ENV === 'development' ? 'demo' : 'denied');
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) return setAccess('denied');
      const { data } = await supabase.from('profiles').select('role').eq('id', user.id).single();
      setAccess(data?.role === 'admin' ? 'ok' : 'denied');
    })();
  }, []);

  if (access === 'loading') return <main className="dashboard">جارٍ التحقق...</main>;
  if (access === 'denied')
    return (
      <main className="dashboard">
        <div className="notice">هذه الصفحة للأدمن فقط.</div>
        <Link href="/login" className="text-link">تسجيل الدخول</Link>
      </main>
    );

  const rows = DATA.filter((r) => prof < 0 || r.prof === prof);
  const found = rows.filter((r) => `${PROFS[r.prof]} ${r.pro} ${r.con}`.includes(query.trim()));

  return (
    <main className="app-shell">
      <div className="dashboard">
        <h1>لوحة الأدمن</h1>
        <div className="notice">
          كل الردود هنا وهمية للعرض فقط.{access === 'demo' && ' وضع تجريبي: Supabase غير مربوط، فالتحقق من الأدمن متوقف.'}
        </div>
        <nav style={{ display: 'flex', flexWrap: 'wrap', gap: 8, margin: '14px 0' }}>
          {TABS.map((t, i) => (
            <button key={t} className={`button ${tab === i ? 'button-primary' : 'button-outline'}`} onClick={() => setTab(i)}>{t}</button>
          ))}
        </nav>

        {tab < 3 && (
          <select value={prof} onChange={(e) => setProf(Number(e.target.value))} aria-label="الدكتور">
            <option value={-1}>كل الدكاترة</option>
            {PROFS.map((p, i) => <option key={p} value={i}>{p}</option>)}
          </select>
        )}

        {tab === 0 && (
          <>
            <section className="panel moderation-card">
              <h3>عدد الردود: {rows.length} · المتوسط العام: {mean(rows.map(score)).toFixed(2)} من 5</h3>
              {CRITERIA.map((c, k) => {
                const v = mean(rows.map((r) => r.scores[k]));
                return <Bar key={c} label={c} value={v} max={5} text={v.toFixed(1)} />;
              })}
            </section>
            <section className="panel moderation-card">
              <h3>متوسط كل دكتور</h3>
              {PROFS.map((p, i) => {
                const list = DATA.filter((r) => r.prof === i);
                const v = mean(list.map(score));
                return <Bar key={p} label={p} value={v} max={5} text={list.length >= minCount ? v.toFixed(1) : '–'} />;
              })}
            </section>
          </>
        )}

        {tab === 1 && CRITERIA.map((c, k) => (
          <section className="panel moderation-card" key={c}>
            <h3>كيف تقيّم {c}؟</h3>
            {[5, 4, 3, 2, 1].map((n) => {
              const count = rows.filter((r) => r.scores[k] === n).length;
              return <Bar key={n} label={`${n} من 5`} value={count} max={rows.length} text={String(count)} />;
            })}
          </section>
        ))}

        {tab === 2 && (
          <>
            <input value={query} onChange={(e) => setQuery(e.target.value)} placeholder="ابحث في الردود..." aria-label="بحث" />
            <p className="muted">النتائج: {found.length}</p>
            {found.map((r) => (
              <article className="panel moderation-card" key={r.id}>
                <b>{PROFS[r.prof]}</b>
                <div className="review-scores">
                  {CRITERIA.map((c, k) => <span key={c}>{c}: {r.scores[k]}/5</span>)}
                </div>
                <p><b>الإيجابيات:</b> {r.pro}</p>
                <p><b>السلبيات:</b> {r.con}</p>
              </article>
            ))}
          </>
        )}

        {tab === 3 && (
          <section className="panel moderation-card">
            <h3>الإعدادات</h3>
            <p className="muted">للعرض فقط، ترجع لوضعها عند تحديث الصفحة.</p>
            <label>أقل عدد ردود لإظهار متوسط الدكتور
              <input type="number" min={1} value={minCount} onChange={(e) => setMinCount(Number(e.target.value))} />
            </label>
            <label style={{ display: 'flex', gap: 8, marginTop: 12 }}>
              <input type="checkbox" style={{ width: 'auto' }} checked={open} onChange={(e) => setOpen(e.target.checked)} />
              استقبال التقييمات {open ? 'مفتوح' : 'مغلق'}
            </label>
          </section>
        )}
      </div>
    </main>
  );
}
