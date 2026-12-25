import React, { useEffect, useState } from 'react';
import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDocs,
  serverTimestamp,
  updateDoc,
} from 'firebase/firestore';
import { db } from '../firebase';

const mapStatusType = (status) => {
  if (status === 'نشط' || status === 'في جولة') return 'success';
  if (status === 'راحه') return 'warning';
  if (status === 'موقوف' || status === 'اجازه' || status === 'غير متاح') {
    return 'danger';
  }
  return 'offline';
};

const EMPTY_FORM = {
  name: '',
  district: '',
  role: '',
  phone: '',
  status: 'نشط',
  tasksText: '',
};

const EmployeesManagement = () => {
  const [employees, setEmployees] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [editingId, setEditingId] = useState(null);
  const [form, setForm] = useState(EMPTY_FORM);

  const loadEmployees = async () => {
    setError('');
    try {
      const snapshot = await getDocs(collection(db, 'employees'));
      setEmployees(snapshot.docs.map((d) => ({ ...d.data(), id: d.id })));
    } catch (err) {
      console.error('Error loading employees:', err);
      setError('تعذر تحميل بيانات الموظفين.');
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    loadEmployees();
  }, []);

  const handleSubmit = async (e) => {
    e.preventDefault();
    const name = form.name.trim();
    const district = form.district.trim();
    if (!name || !district) {
      setError('يرجى إدخال اسم الموظف والمنطقة.');
      return;
    }

    const tasks = form.tasksText
      .split(',')
      .map((t) => t.trim())
      .filter(Boolean);

    setSaving(true);
    setError('');
    try {
      const payload = {
        name,
        district,
        role: form.role.trim() || 'متابعة ميدانية',
        phone: form.phone.trim(),
        status: form.status,
        statusType: mapStatusType(form.status),
        tasks,
        updatedAt: serverTimestamp(),
      };
      if (editingId) {
        await updateDoc(doc(db, 'employees', editingId), payload);
      } else {
        await addDoc(collection(db, 'employees'), {
          ...payload,
          createdAt: serverTimestamp(),
        });
      }
      setEditingId(null);
      setForm(EMPTY_FORM);
      await loadEmployees();
    } catch (err) {
      console.error('Error saving employee:', err);
      setError('فشل حفظ بيانات الموظف.');
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (id) => {
    if (!window.confirm('هل تريد حذف هذا الموظف؟')) return;
    try {
      await deleteDoc(doc(db, 'employees', id));
      setEmployees((prev) => prev.filter((emp) => emp.id !== id));
    } catch (err) {
      console.error('Error deleting employee:', err);
      setError('فشل حذف الموظف.');
    }
  };

  return (
    <div dir="rtl">
      <header className="top-header">
        <div className="header-titles">
          <h2>إدارة الموظفين ومديري المناطق</h2>
          <p>إضافة وتعديل الموظفين المسؤولين عن متابعة وإصلاح البلاغات الميدانية.</p>
        </div>
      </header>

      {error && (
        <div
          style={{
            background: '#fee2e2',
            color: '#b91c1c',
            padding: '12px 16px',
            borderRadius: '10px',
            marginBottom: '16px',
            fontSize: '14px',
          }}
        >
          {error}
        </div>
      )}

      <form
        onSubmit={handleSubmit}
        style={{
          background: '#fff',
          padding: '20px',
          borderRadius: '16px',
          marginBottom: '24px',
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))',
          gap: '12px',
          boxShadow: '0 4px 15px rgba(0,0,0,0.04)',
        }}
      >
        <input
          type="text"
          placeholder="الاسم"
          value={form.name}
          onChange={(e) => setForm((p) => ({ ...p, name: e.target.value }))}
          style={{ padding: '10px', borderRadius: '10px', border: '1px solid #ddd', fontFamily: 'inherit' }}
        />
        <input
          type="text"
          placeholder="المنطقة / الحي"
          value={form.district}
          onChange={(e) => setForm((p) => ({ ...p, district: e.target.value }))}
          style={{ padding: '10px', borderRadius: '10px', border: '1px solid #ddd', fontFamily: 'inherit' }}
        />
        <input
          type="text"
          placeholder="الدور الوظيفي"
          value={form.role}
          onChange={(e) => setForm((p) => ({ ...p, role: e.target.value }))}
          style={{ padding: '10px', borderRadius: '10px', border: '1px solid #ddd', fontFamily: 'inherit' }}
        />
        <input
          type="text"
          placeholder="رقم الهاتف"
          value={form.phone}
          onChange={(e) => setForm((p) => ({ ...p, phone: e.target.value }))}
          style={{ padding: '10px', borderRadius: '10px', border: '1px solid #ddd', fontFamily: 'inherit' }}
        />
        <select
          value={form.status}
          onChange={(e) => setForm((p) => ({ ...p, status: e.target.value }))}
          style={{ padding: '10px', borderRadius: '10px', border: '1px solid #ddd', fontFamily: 'inherit' }}
        >
          <option value="نشط">نشط</option>
          <option value="في جولة">في جولة</option>
          <option value="راحه">راحه</option>
          <option value="اجازه">اجازه</option>
          <option value="غير متاح">غير متاح</option>
        </select>
        <input
          type="text"
          placeholder="المهام (مفصولة بفاصلة)"
          value={form.tasksText}
          onChange={(e) => setForm((p) => ({ ...p, tasksText: e.target.value }))}
          style={{ padding: '10px', borderRadius: '10px', border: '1px solid #ddd', fontFamily: 'inherit' }}
        />
        <div style={{ gridColumn: '1 / -1', display: 'flex', gap: '10px' }}>
          <button
            type="submit"
            disabled={saving}
            style={{
              padding: '10px 20px',
              background: '#ed6b1f',
              color: '#fff',
              border: 'none',
              borderRadius: '10px',
              cursor: 'pointer',
              fontFamily: 'inherit',
              fontWeight: 700,
            }}
          >
            {saving ? 'جاري الحفظ...' : editingId ? 'حفظ التعديل' : 'إضافة موظف'}
          </button>
          {editingId && (
            <button
              type="button"
              onClick={() => {
                setEditingId(null);
                setForm(EMPTY_FORM);
              }}
              style={{
                padding: '10px 16px',
                background: '#e5e7eb',
                border: 'none',
                borderRadius: '10px',
                cursor: 'pointer',
                fontFamily: 'inherit',
              }}
            >
              إلغاء
            </button>
          )}
        </div>
      </form>

      <div className="table-container">
        {isLoading ? (
          <p style={{ textAlign: 'center', padding: '24px' }}>جاري تحميل الموظفين...</p>
        ) : (
          <table className="reports-table">
            <thead>
              <tr>
                <th>الاسم</th>
                <th>المنطقة</th>
                <th>الدور</th>
                <th>الحالة</th>
                <th>إجراءات</th>
              </tr>
            </thead>
            <tbody>
              {employees.map((emp) => (
                <tr key={emp.id}>
                  <td style={{ fontWeight: 700 }}>{emp.name}</td>
                  <td>{emp.district}</td>
                  <td>{emp.role || 'متابعة ميدانية'}</td>
                  <td>
                    <span className={`status-badge ${emp.statusType || mapStatusType(emp.status)}`}>
                      {emp.status || 'غير متاح'}
                    </span>
                  </td>
                  <td>
                    <div style={{ display: 'flex', gap: '8px', justifyContent: 'center' }}>
                      <button
                        type="button"
                        onClick={() => {
                          setEditingId(emp.id);
                          setForm({
                            name: emp.name || '',
                            district: emp.district || '',
                            role: emp.role || '',
                            phone: emp.phone || '',
                            status: emp.status || 'نشط',
                            tasksText: Array.isArray(emp.tasks) ? emp.tasks.join(', ') : '',
                          });
                        }}
                        style={{
                          padding: '6px 12px',
                          background: '#ed6b1f',
                          color: '#fff',
                          border: 'none',
                          borderRadius: '8px',
                          cursor: 'pointer',
                          fontFamily: 'inherit',
                        }}
                      >
                        تعديل
                      </button>
                      <button
                        type="button"
                        onClick={() => handleDelete(emp.id)}
                        style={{
                          padding: '6px 12px',
                          background: '#e53935',
                          color: '#fff',
                          border: 'none',
                          borderRadius: '8px',
                          cursor: 'pointer',
                          fontFamily: 'inherit',
                        }}
                      >
                        حذف
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
              {employees.length === 0 && (
                <tr>
                  <td colSpan="5" style={{ textAlign: 'center', padding: '24px', color: '#888' }}>
                    لا توجد بيانات موظفين حاليًا.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        )}
      </div>
    </div>
  );
};

export default EmployeesManagement;
