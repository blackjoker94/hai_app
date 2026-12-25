import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { collection, getDocs, doc, updateDoc, serverTimestamp } from 'firebase/firestore';
import { db } from '../firebase';
import {
  normalizeReportStatus,
  parseFirestoreDate,
  serializeReportForNavigation,
  translateReportTitle,
} from '../utils/reportUtils';
import { uploadImageToCloudinary } from '../utils/cloudinaryUpload';

const SEVERITY_META = {
  critical: { label: 'عاجلة', color: '#e53935', bg: '#fde8e8' },
  medium: { label: 'متوسطة', color: '#ed6b1f', bg: '#fff3e0' },
  low: { label: 'منخفضة', color: '#28c76f', bg: '#e6f7ed' },
};

const Reports = () => {
  const [reportsData, setReportsData] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [fetchError, setFetchError] = useState('');
  const [updateError, setUpdateError] = useState('');
  const [updatingIds, setUpdatingIds] = useState(() => new Set());
  const [failedImageIds, setFailedImageIds] = useState(() => new Set());
  const [selectedTitle, setSelectedTitle] = useState('الكل');
  const [searchQuery, setSearchQuery] = useState('');
  const [severityFilter, setSeverityFilter] = useState('all');
  const [proofModalPost, setProofModalPost] = useState(null);
  const [proofFile, setProofFile] = useState(null);
  const [proofSubmitting, setProofSubmitting] = useState(false);
  const [proofError, setProofError] = useState('');
  const navigate = useNavigate();

  useEffect(() => {
    let cancelled = false;

    const fetchReports = async () => {
      try {
        const snapshot = await getDocs(collection(db, 'posts'));
        if (cancelled) return;

        const posts = snapshot.docs
          .map((d) => ({
            ...d.data(),
            _id: d.id,
            id: d.id,
          }))
          .sort((a, b) => {
            const ta = parseFirestoreDate(a.createdAt)?.getTime() ?? 0;
            const tb = parseFirestoreDate(b.createdAt)?.getTime() ?? 0;
            return tb - ta;
          });
        setReportsData(posts);
      } catch (err) {
        console.error('Error fetching reports:', err);
        if (!cancelled) {
          setFetchError('تعذر تحميل البلاغات، يرجى المحاولة مرة أخرى.');
        }
      } finally {
        if (!cancelled) {
          setIsLoading(false);
        }
      }
    };

    fetchReports();

    return () => {
      cancelled = true;
    };
  }, []);

  if (isLoading) {
    return (
      <p style={{ textAlign: 'center', padding: '20px' }}>
        جاري تحميل البيانات...
      </p>
    );
  }

  const commitStatusUpdate = async (postId, newStatus, afterImageUrl = null) => {
    setUpdateError('');
    setUpdatingIds((prev) => new Set(prev).add(postId));

    try {
      const updatePayload = {
        status: newStatus,
        updatedAt: serverTimestamp(),
      };
      if (afterImageUrl) {
        updatePayload.afterImageUrl = afterImageUrl;
      }
      await updateDoc(doc(db, 'posts', postId), updatePayload);
      await updateDoc(doc(db, 'active_issues', postId), {
        status: newStatus,
        updatedAt: serverTimestamp(),
      }).catch(() => {});
      setReportsData((prev) =>
        prev.map((p) =>
          p._id === postId
            ? {
                ...p,
                status: newStatus,
                ...(afterImageUrl ? { afterImageUrl } : {}),
              }
            : p,
        ),
      );
      return true;
    } catch (err) {
      console.error('فشل تحديث الحالة:', err);
      setUpdateError('فشل تحديث حالة البلاغ، يرجى المحاولة مرة أخرى.');
      return false;
    } finally {
      setUpdatingIds((prev) => {
        const next = new Set(prev);
        next.delete(postId);
        return next;
      });
    }
  };

  const handleStatusChange = (report, newStatus) => {
    if (newStatus === 'تم التصليح') {
      setProofFile(null);
      setProofError('');
      setProofModalPost(report);
      return;
    }
    commitStatusUpdate(report._id, newStatus);
  };

  const handleConfirmResolve = async (withPhoto) => {
    if (!proofModalPost) return;
    setProofSubmitting(true);
    setUpdateError('');
    setProofError('');
    try {
      let afterUrl = null;
      if (withPhoto && proofFile) {
        afterUrl = await uploadImageToCloudinary(proofFile);
      }
      const ok = await commitStatusUpdate(proofModalPost._id, 'تم التصليح', afterUrl);
      if (ok) {
        setProofModalPost(null);
        setProofFile(null);
      } else {
        setProofError('فشل تحديث حالة البلاغ، يرجى المحاولة مرة أخرى.');
      }
    } catch (err) {
      setProofError(err.message || 'فشل رفع صورة ما بعد الإصلاح.');
    } finally {
      setProofSubmitting(false);
    }
  };

  const uniqueTitles = [
    'الكل',
    ...new Set(reportsData.map((report) => translateReportTitle(report.title))),
  ];
  const normalizedQuery = searchQuery.trim().toLowerCase();
  const filteredReports = reportsData.filter((report) => {
    const matchTitle =
      selectedTitle === 'الكل' ||
      translateReportTitle(report.title) === selectedTitle;
    if (!matchTitle) return false;

    const sev = String(report.severity || 'medium').trim().toLowerCase();
    const matchSev = severityFilter === 'all' || sev === severityFilter;
    if (!matchSev) return false;

    if (!normalizedQuery) return true;
    const hay = [
      report._id,
      report.title,
      translateReportTitle(report.title),
      report.district,
      report.creatorName,
      report.description,
    ]
      .filter(Boolean)
      .join(' ')
      .toLowerCase();
    return hay.includes(normalizedQuery);
  });

  return (
    <>
      <header className="top-header">
        <div className="header-titles">
          <h2>صفحة البلاغات</h2>
          <p>لوحة متابعة مركزية لعرض جميع البلاغات.</p>
        </div>
        <div className="header-actions">
          <div className="search-box">
            <i className="fas fa-search search-icon"></i>
            <input
              type="text"
              placeholder="ابحث بالرقم أو العنوان أو الحي..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
            />
          </div>
          <select
            value={severityFilter}
            onChange={(e) => setSeverityFilter(e.target.value)}
            style={{
              padding: '9px 12px',
              borderRadius: '20px',
              border: '1px solid #ddd',
              background: '#fff',
              fontFamily: 'inherit',
              fontSize: '13px',
            }}
          >
            <option value="all">كل الخطورات</option>
            <option value="critical">عاجلة</option>
            <option value="medium">متوسطة</option>
            <option value="low">منخفضة</option>
          </select>
          <div className="user-avatar">
            <i className="fas fa-user avatar-icon"></i>
          </div>
        </div>
      </header>

      {(fetchError || updateError) && (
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
          {fetchError || updateError}
        </div>
      )}

      <div className="modern-filter-container">
        <div className="filter-scroll-area">
          {uniqueTitles.map((title, index) => (
            <button
              key={index}
              onClick={() => setSelectedTitle(title)}
              className={`modern-filter-btn ${selectedTitle === title ? 'active' : ''}`}
            >
              {title}
              {selectedTitle === title && (
                <span className="badge">
                  {title === 'الكل'
                    ? reportsData.length
                    : reportsData.filter(
                        (r) => translateReportTitle(r.title) === title,
                      ).length}
                </span>
              )}
            </button>
          ))}
        </div>
      </div>

      <div className="section-title">
        <h3>
          الجدول الرئيسي{' '}
          {selectedTitle !== 'الكل' && `( البلاغات بعنوان: ${selectedTitle})`}
        </h3>
      </div>

      <div className="table-container">
        <table className="reports-table">
          <thead>
            <tr>
              <th>رقم البلاغ</th>
              <th>صورة البلاغ</th>
              <th>عنوان المشكله</th>
              <th>الخطورة</th>
              <th>الحاله</th>
              <th>المزيد</th>
            </tr>
          </thead>
          <tbody>
            {filteredReports.map((report, index) => {
              const normalizedStatus = normalizeReportStatus(report.status);
              const isUpdating = updatingIds.has(report._id);
              const showImage =
                Boolean(report.imageUrl) && !failedImageIds.has(report._id);
              const sevKey = String(report.severity || 'medium')
                .trim()
                .toLowerCase();
              const sevMeta = SEVERITY_META[sevKey] || SEVERITY_META.medium;

              return (
                <tr
                  key={report._id || index}
                  onClick={() =>
                    navigate(`/details/${report._id}`, {
                      state: { report: serializeReportForNavigation(report) },
                    })
                  }
                  style={{ cursor: 'pointer' }}
                >
                  <td className="text-muted">
                    #{report._id ? report._id.toString().slice(-9) : '0000'}
                  </td>

                  <td>
                    <div className="report-image-placeholder">
                      {showImage ? (
                        <img
                          src={report.imageUrl}
                          alt="بلاغ"
                          onError={() =>
                            setFailedImageIds((prev) =>
                              new Set(prev).add(report._id),
                            )
                          }
                        />
                      ) : null}
                    </div>
                  </td>

                  <td className="text-muted">
                    {translateReportTitle(report.title)}
                  </td>

                  <td>
                    <span
                      style={{
                        background: sevMeta.bg,
                        color: sevMeta.color,
                        padding: '3px 10px',
                        borderRadius: '10px',
                        fontSize: '11px',
                        fontWeight: 700,
                      }}
                    >
                      {sevMeta.label}
                    </span>
                  </td>

                  <td>
                    <div className="status-cell">
                      <span
                        className={`status-dot ${
                          normalizedStatus === 'تم التصليح'
                            ? 'success'
                            : normalizedStatus === 'تحت التصليح'
                              ? 'warning'
                              : 'danger'
                        }`}
                      ></span>
                      <span className="status-text">{normalizedStatus}</span>
                    </div>
                  </td>

                  <td>
                    <select
                      id={`status-${report._id}`}
                      name={`status-${report._id}`}
                      className="status-select-input"
                      value={normalizedStatus}
                      disabled={isUpdating}
                      onClick={(e) => e.stopPropagation()}
                      onChange={(e) => handleStatusChange(report, e.target.value)}
                    >
                      <option value="قيد المراجعه">قيد المراجعه</option>
                      <option value="تحت التصليح">تحت التصليح</option>
                      <option value="تم التصليح">تم التصليح</option>
                    </select>
                  </td>
                </tr>
              );
            })}

            {filteredReports.length === 0 && (
              <tr>
                <td
                  colSpan="6"
                  style={{ textAlign: 'center', padding: '30px', color: '#888' }}
                >
                  لا توجد بلاغات تندرج تحت هذا الفلتر حالياً.
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {proofModalPost && (
        <div
          dir="rtl"
          style={{
            position: 'fixed',
            inset: 0,
            background: 'rgba(0,0,0,0.45)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            zIndex: 2000,
            padding: '16px',
          }}
        >
          <div
            style={{
              background: '#fff',
              borderRadius: '16px',
              padding: '24px',
              maxWidth: '420px',
              width: '100%',
              boxShadow: '0 10px 30px rgba(0,0,0,0.2)',
            }}
          >
            <h3 style={{ marginBottom: '10px' }}>تأكيد الإصلاح وإرفاق صورة</h3>
            <p style={{ fontSize: '13px', color: '#555', marginBottom: '14px' }}>
              يمكنك إرفاق صورة بعد الإصلاح لتظهر للمواطن في تفاصيل البلاغ.
            </p>
            <input
              type="file"
              accept="image/*"
              onChange={(e) => {
                setProofError('');
                setProofFile(e.target.files?.[0] || null);
              }}
              disabled={proofSubmitting}
              style={{ marginBottom: '12px', width: '100%' }}
            />
            {proofError && (
              <div
                style={{
                  background: '#fee2e2',
                  color: '#b91c1c',
                  padding: '8px 12px',
                  borderRadius: '8px',
                  marginBottom: '12px',
                  fontSize: '13px',
                }}
              >
                {proofError}
              </div>
            )}
            <div style={{ display: 'flex', gap: '8px', flexWrap: 'wrap' }}>
              <button
                type="button"
                disabled={proofSubmitting || !proofFile}
                onClick={() => handleConfirmResolve(true)}
                style={{
                  padding: '8px 14px',
                  background: '#28c76f',
                  color: '#fff',
                  border: 'none',
                  borderRadius: '8px',
                  cursor: 'pointer',
                  fontFamily: 'inherit',
                  fontWeight: 700,
                }}
              >
                {proofSubmitting ? 'جاري الرفع...' : 'رفع الصورة وإغلاق البلاغ'}
              </button>
              <button
                type="button"
                disabled={proofSubmitting}
                onClick={() => handleConfirmResolve(false)}
                style={{
                  padding: '8px 14px',
                  background: '#ed6b1f',
                  color: '#fff',
                  border: 'none',
                  borderRadius: '8px',
                  cursor: 'pointer',
                  fontFamily: 'inherit',
                }}
              >
                تأكيد بدون صورة
              </button>
              <button
                type="button"
                disabled={proofSubmitting}
                onClick={() => {
                  setProofModalPost(null);
                  setProofFile(null);
                  setProofError('');
                }}
                style={{
                  padding: '8px 14px',
                  background: '#e5e7eb',
                  border: 'none',
                  borderRadius: '8px',
                  cursor: 'pointer',
                  fontFamily: 'inherit',
                }}
              >
                إلغاء
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
};

export default Reports;