import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'تقييم أعضاء هيئة التدريس | جامعة حائل', description: 'منصة طلابية لتقييم المقررات وأعضاء هيئة التدريس بجامعة حائل' };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="ar" dir="rtl"><body>{children}</body></html>;
}
