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

const Reports = () => {
  const [reportsData, setReportsData] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [fetchError, setFetchError] = useState('');
  const [updateError, setUpdateError] = useState('');
  const [updatingIds, setUpdatingIds] = useState(() => new Set());
  const [failedImageIds, setFailedImageIds] = useState(() => new Set());
  const [selectedTitle, setSelectedTitle] = useState('الكل');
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

  const updateStatus = async (postId, newStatus) => {
    setUpdateError('');
    setUpdatingIds((prev) => new Set(prev).add(postId));

    try {
      await updateDoc(doc(db, 'posts', postId), {
        status: newStatus,
        updatedAt: serverTimestamp(),
      });
      await updateDoc(doc(db, 'active_issues', postId), {
        status: newStatus,
        updatedAt: serverTimestamp(),
      }).catch(() => {});
      setReportsData((prev) =>
        prev.map((p) => (p._id === postId ? { ...p, status: newStatus } : p)),
      );
    } catch (err) {
      console.error('فشل تحديث الحالة:', err);
      setUpdateError('فشل تحديث حالة البلاغ، يرجى المحاولة مرة أخرى.');
    } finally {
      setUpdatingIds((prev) => {
        const next = new Set(prev);
        next.delete(postId);
        return next;
      });
    }
  };

  const uniqueTitles = [
    'الكل',
    ...new Set(reportsData.map((report) => translateReportTitle(report.title))),
  ];
  const filteredReports =
    selectedTitle === 'الكل'
      ? reportsData
      : reportsData.filter(
          (report) => translateReportTitle(report.title) === selectedTitle,
        );

  return (
    <>
      <header className="top-header">
        <div className="header-titles">
          <h2>صفحة البلاغات</h2>
          <p>لوحة متابعة مركزية لعرض جميع البلاغات.</p>
        </div>
        <div className="header-actions">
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
                      onChange={(e) => updateStatus(report._id, e.target.value)}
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
                  colSpan="5"
                  style={{ textAlign: 'center', padding: '30px', color: '#888' }}
                >
                  لا توجد بلاغات تندرج تحت هذا العنوان حالياً.
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </>
  );
};

export default Reports;