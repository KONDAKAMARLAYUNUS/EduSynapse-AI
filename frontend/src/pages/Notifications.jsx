
import { useEffect, useState } from 'react';
import { api } from '../services/api.js';
import { LoadingState } from '../components/ui.jsx';

export default function Notifications() {
  const [notifications, setNotifications] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    let active = true;

    api.get('/notifications')
      .then((data) => {
        if (active) setNotifications(Array.isArray(data) ? data : []);
      })
      .catch((err) => {
        if (active) setError(err.message || 'Unable to load notifications.');
      })
      .finally(() => {
        if (active) setLoading(false);
      });

    return () => {
      active = false;
    };
  }, []);

  const sent = notifications.filter((n) => n.status === 'SENT').length;
  const failed = notifications.filter((n) => n.status === 'FAILED').length;
  const skipped = notifications.filter((n) => n.status === 'SKIPPED').length;

  if (loading) return <LoadingState label="Loading notifications..." />;

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-semibold">Attendance Notifications</h1>
        <p className="mt-1 text-sm text-ink-muted">
          Email and SMS alerts generated when students are marked absent.
        </p>
      </div>

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {[
          { label: 'Total', value: notifications.length },
          { label: 'Sent', value: sent },
          { label: 'Failed', value: failed },
          { label: 'Skipped', value: skipped },
        ].map((item) => (
          <div key={item.label} className="card p-5">
            <p className="text-sm text-ink-muted">{item.label}</p>
            <p className="mt-2 text-2xl font-semibold">{item.value}</p>
          </div>
        ))}
      </div>

      {error && (
        <div className="rounded-xl border border-rose-500/30 bg-rose-500/10 p-4 text-sm text-rose-300">
          {error}
        </div>
      )}

      <div className="card overflow-hidden">
        <div className="border-b border-navy-line p-4">
          <h2 className="font-semibold">Notification History</h2>
          <p className="mt-1 text-xs text-ink-muted">
            Latest notifications appear first.
          </p>
        </div>

        {notifications.length === 0 ? (
          <div className="p-10 text-center text-sm text-ink-muted">
            No attendance notifications found.
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full min-w-[850px] text-left text-sm">
              <thead className="bg-navy-raised text-ink-muted">
                <tr>
                  <th className="px-4 py-3">Student</th>
                  <th className="px-4 py-3">Channel</th>
                  <th className="px-4 py-3">Recipient</th>
                  <th className="px-4 py-3">Status</th>
                  <th className="px-4 py-3">Date & Time</th>
                </tr>
              </thead>
              <tbody>
                {notifications.map((item) => (
                  <tr key={item.id} className="border-t border-navy-line">
                    <td className="px-4 py-3 font-medium">
                      {item.studentName || `Student #${item.studentId}`}
                    </td>
                    <td className="px-4 py-3">{item.channel}</td>
                    <td className="px-4 py-3">{item.recipient || 'Not provided'}</td>
                    <td className="px-4 py-3">
                      <span className={`rounded-full px-2.5 py-1 text-xs font-medium ${
                        item.status === 'SENT'
                          ? 'bg-emerald-500/15 text-emerald-300'
                          : item.status === 'FAILED'
                            ? 'bg-rose-500/15 text-rose-300'
                            : item.status === 'SKIPPED'
                              ? 'bg-amber-500/15 text-amber-300'
                              : 'bg-slate-500/15 text-slate-300'
                      }`}>
                        {item.status}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-ink-muted">
                      {item.createdAt
                        ? new Date(item.createdAt).toLocaleString()
                        : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
