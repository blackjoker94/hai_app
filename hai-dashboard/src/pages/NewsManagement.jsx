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
import { uploadImageToCloudinary } from '../utils/cloudinaryUpload';

const NewsManagement = () => {
  const [newsList, setNewsList] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState('');
  const [editingId, setEditingId] = useState(null);
  const [form, setForm] = useState({ title: '', description: '', imageUrl: '' });

  const loadNews = async () => {
    setError('');
    try {
      const snapshot = await getDocs(collection(db, 'news'));
      setNewsList(snapshot.docs.map((d) => ({ ...d.data(), id: d.id })));
    } catch (err) {
      console.error('Error loading news:', err);
      setError('تعذر تحميل أخبار المدينة.');
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    loadNews();
  }, []);

  const resetForm = () => {
    setEditingId(null);
    setForm({ title: '', description: '', imageUrl: '' });
  };

  const handleImageUpload = async (e) => {
    const inputEl = e.target;
    const file = inputEl.files?.[0];
    if (!file) return;
    setError('');
    setUploading(true);
    try {
      const url = await uploadImageToCloudinary(file);
      setForm((prev) => ({ ...prev, imageUrl: url }));
    } catch (err) {
      setError(err.message || 'فشل رفع الصورة.');
    } finally {
      setUploading(false);
      if (inputEl) inputEl.value = '';
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const title = form.title.trim();
    const description = form.description.trim();
    if (!title || !description) {
      setError('يرجى إدخال عنوان الخبر والوصف.');
      return;
    }

    setSaving(true);
    setError('');
    try {
      const payload = {
        title,
        description,
        imageUrl: form.imageUrl.trim(),
        updatedAt: serverTimestamp(),
      };
      if (editingId) {
        await updateDoc(doc(db, 'news', editingId), payload);
      } else {
        await addDoc(collection(db, 'news'), {
          ...payload,
          createdAt: serverTimestamp(),
        });
      }
      resetForm();
      await loadNews();
    } catch (err) {
      console.error('Error saving news:', err);
      setError('فشل حفظ الخبر، يرجى المحاولة مرة أخرى.');
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (id) => {
    if (!window.confirm('هل تريد حذف هذا الخبر؟')) return;
    try {
      await deleteDoc(doc(db, 'news', id));
      setNewsList((prev) => prev.filter((item) => item.id !== id));
    } catch (err) {
      console.error('Error deleting news:', err);
      setError('فشل حذف الخبر.');
    }
  };

  return (
    <div dir="rtl">
      <header className="top-header">
        <div className="header-titles">
          <h2>أخبار المدينة</h2>
          <p>إضافة وتعديل وحذف الأخبار التي تظهر للمواطنين في الصفحة الرئيسية.</p>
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
          gap: '12px',
          boxShadow: '0 4px 15px rgba(0,0,0,0.04)',
        }}
      >
        <h3>{editingId ? 'تعديل خبر' : 'نشر خبر جديد'}</h3>
        <input
          type="text"
          placeholder="عنوان الخبر"
          value={form.title}
          onChange={(e) => setForm((p) => ({ ...p, title: e.target.value }))}
          style={{
            padding: '10px 14px',
            borderRadius: '10px',
            border: '1px solid #ddd',
            fontFamily: 'inherit',
          }}
        />
        <textarea
          rows={3}
          placeholder="تفاصيل الخبر"
          value={form.description}
          onChange={(e) => setForm((p) => ({ ...p, description: e.target.value }))}
          style={{
            padding: '10px 14px',
            borderRadius: '10px',
            border: '1px solid #ddd',
            fontFamily: 'inherit',
          }}
        />
        <div style={{ display: 'flex', gap: '10px', alignItems: 'center', flexWrap: 'wrap' }}>
          <input
            type="url"
            placeholder="رابط صورة (اختياري)"
            value={form.imageUrl}
            onChange={(e) => setForm((p) => ({ ...p, imageUrl: e.target.value }))}
            style={{
              flex: 1,
              minWidth: '220px',
              padding: '10px 14px',
              borderRadius: '10px',
              border: '1px solid #ddd',
              fontFamily: 'inherit',
            }}
          />
          <label
            style={{
              padding: '10px 16px',
              background: '#f3f4f6',
              borderRadius: '10px',
              cursor: 'pointer',
              fontSize: '13px',
              fontWeight: 600,
            }}
          >
            {uploading ? 'جاري الرفع...' : 'رفع صورة'}
            <input
              type="file"
              accept="image/*"
              onChange={handleImageUpload}
              disabled={uploading}
              style={{ display: 'none' }}
            />
          </label>
        </div>
        <div style={{ display: 'flex', gap: '10px' }}>
          <button
            type="submit"
            disabled={saving || uploading}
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
            {saving ? 'جاري الحفظ...' : editingId ? 'حفظ التعديل' : 'نشر الخبر'}
          </button>
          {editingId && (
            <button
              type="button"
              onClick={resetForm}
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
          <p style={{ textAlign: 'center', padding: '24px' }}>جاري تحميل الأخبار...</p>
        ) : (
          <table className="reports-table">
            <thead>
              <tr>
                <th>الصورة</th>
                <th>العنوان</th>
                <th>الوصف</th>
                <th>إجراءات</th>
              </tr>
            </thead>
            <tbody>
              {newsList.map((item) => (
                <tr key={item.id}>
                  <td>
                    <div className="report-image-placeholder">
                      {item.imageUrl ? <img src={item.imageUrl} alt={item.title} /> : null}
                    </div>
                  </td>
                  <td style={{ fontWeight: 700 }}>{item.title}</td>
                  <td className="text-muted" style={{ maxWidth: '360px' }}>
                    {item.description}
                  </td>
                  <td>
                    <div style={{ display: 'flex', gap: '8px', justifyContent: 'center' }}>
                      <button
                        type="button"
                        onClick={() => {
                          setEditingId(item.id);
                          setForm({
                            title: item.title || '',
                            description: item.description || '',
                            imageUrl: item.imageUrl || '',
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
                        onClick={() => handleDelete(item.id)}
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
              {newsList.length === 0 && (
                <tr>
                  <td colSpan="4" style={{ textAlign: 'center', padding: '24px', color: '#888' }}>
                    لا توجد أخبار منشورة حاليًا.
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

export default NewsManagement;
