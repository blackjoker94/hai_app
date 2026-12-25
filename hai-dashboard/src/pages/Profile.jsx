import React, { useState, useEffect } from 'react';
import { useLocation, useNavigate, useParams } from 'react-router-dom';
import {
  collection,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  updateDoc,
} from 'firebase/firestore';
import { db } from '../firebase';
import {
  formatReportDate,
  normalizeReportStatus,
  parseFirestoreDate,
  translateReportTitle,
} from '../utils/reportUtils';
import { uploadImageToCloudinary } from '../utils/cloudinaryUpload';
import './Profile.css';

const Profile = () => {
  const { id } = useParams();
  const location = useLocation();
  const navigate = useNavigate();
  const stateReport = location.state?.report ?? null;

  const [reportData, setReportData] = useState(stateReport);
  const [isLoadingReport, setIsLoadingReport] = useState(!stateReport);
  const [reportError, setReportError] = useState('');
  const [geoDistrict, setGeoDistrict] = useState('جاري تحديد الموقع...');
  const [imageFailed, setImageFailed] = useState(false);
  const [employees, setEmployees] = useState([]);
  const [uploadingProof, setUploadingProof] = useState(false);
  const [assigning, setAssigning] = useState(false);
  const [actionMessage, setActionMessage] = useState('');

  useEffect(() => {
    getDocs(collection(db, 'employees'))
      .then((snap) => {
        setEmployees(snap.docs.map((d) => ({ ...d.data(), id: d.id })));
      })
      .catch(() => {});
  }, []);

  useEffect(() => {
    let cancelled = false;
    setImageFailed(false);

    if (stateReport && (!id || stateReport._id === id || stateReport.id === id)) {
      setReportData(stateReport);
      setIsLoadingReport(false);
      setReportError('');
      if (id) {
        getDoc(doc(db, 'posts', id))
          .then((snap) => {
            if (cancelled || !snap.exists()) return;
            setReportData({ ...snap.data(), _id: snap.id, id: snap.id });
          })
          .catch(() => {});
      }
      return () => {
        cancelled = true;
      };
    }

    const loadReport = async () => {
      setIsLoadingReport(true);
      setReportError('');

      try {
        if (id) {
          const snap = await getDoc(doc(db, 'posts', id));
          if (cancelled) return;
          if (snap.exists()) {
            setReportData({ ...snap.data(), _id: snap.id, id: snap.id });
          } else {
            setReportData(null);
            setReportError('لم يتم العثور على البلاغ المطلوب.');
          }
        } else {
          // Sidebar /details shortcut: load the most recent report automatically
          const snapshot = await getDocs(collection(db, 'posts'));
          if (cancelled) return;

          const posts = snapshot.docs
            .map((d) => ({ ...d.data(), _id: d.id, id: d.id }))
            .sort((a, b) => {
              const ta = parseFirestoreDate(a.createdAt)?.getTime() ?? 0;
              const tb = parseFirestoreDate(b.createdAt)?.getTime() ?? 0;
              return tb - ta;
            });

          if (posts.length > 0) {
            setReportData(posts[0]);
          } else {
            setReportData(null);
            setReportError('لا توجد بلاغات لعرضها حالياً.');
          }
        }
      } catch (err) {
        console.error('Error loading report details:', err);
        if (!cancelled) {
          setReportData(null);
          setReportError('تعذر تحميل بيانات البلاغ، يرجى المحاولة مرة أخرى.');
        }
      } finally {
        if (!cancelled) {
          setIsLoadingReport(false);
        }
      }
    };

    loadReport();

    return () => {
      cancelled = true;
    };
  }, [id, stateReport]);

  const rawLat = reportData?.location?.lat;
  const rawLong = reportData?.location?.long;
  const latNum =
    rawLat !== null && rawLat !== undefined && rawLat !== ''
      ? Number(rawLat)
      : NaN;
  const longNum =
    rawLong !== null && rawLong !== undefined && rawLong !== ''
      ? Number(rawLong)
      : NaN;
  const hasCoords = Number.isFinite(latNum) && Number.isFinite(longNum);

  const hasReport = Boolean(reportData);
  const fallbackDistrict =
    typeof reportData?.district === 'string' ? reportData.district.trim() : '';

  useEffect(() => {
    if (!hasReport) return;
    if (!hasCoords) {
      setGeoDistrict(fallbackDistrict || 'لم يتم تحديد إحداثيات');
      return;
    }

    const controller = new AbortController();
    setGeoDistrict('جاري تحديد الموقع...');

    const fetchAddress = async () => {
      try {
        const response = await fetch(
          `https://nominatim.openstreetmap.org/reverse?format=json&lat=${latNum}&lon=${longNum}&accept-language=ar`,
          { signal: controller.signal },
        );
        if (!response.ok) {
          throw new Error(`Nominatim HTTP ${response.status}`);
        }
        const data = await response.json();

        if (data && data.display_name) {
          const addressParts = data.display_name.split(',');
          const filteredParts = addressParts.filter((part) => isNaN(part.trim()));
          const cleanAddress = filteredParts.slice(0, 3).join('، ').trim();
          setGeoDistrict(
            cleanAddress || fallbackDistrict || 'تعذر جلب العنوان التفصيلي',
          );
        } else {
          setGeoDistrict(fallbackDistrict || 'تعذر جلب العنوان التفصيلي');
        }
      } catch (error) {
        if (error.name === 'AbortError') return;
        console.error('Error:', error);
        setGeoDistrict(fallbackDistrict || 'تعذر جلب العنوان التفصيلي');
      }
    };

    fetchAddress();

    return () => {
      controller.abort();
    };
  }, [hasReport, fallbackDistrict, hasCoords, latNum, longNum]);

  if (isLoadingReport) {
    return (
      <div className="profile-error-page" dir="rtl" style={{ textAlign: 'center', padding: '100px' }}>
        <p style={{ fontSize: '16px', color: '#555' }}>جاري تحميل تفاصيل البلاغ...</p>
      </div>
    );
  }

  if (!reportData) {
    return (
      <div className="profile-error-page" dir="rtl" style={{ textAlign: 'center', padding: '100px' }}>
        <h2>{reportError || 'عفواً، لا توجد بيانات لعرضها!'}</h2>
        <button
          type="button"
          onClick={() => navigate('/reports')}
          style={{
            marginTop: '20px',
            padding: '10px 20px',
            cursor: 'pointer',
            borderRadius: '8px',
            border: 'none',
            backgroundColor: '#e85d04',
            color: '#fff',
            fontFamily: 'inherit',
          }}
        >
          عرض جداول البلاغات
        </button>
      </div>
    );
  }

  const mapUrl = hasCoords
    ? `https://www.openstreetmap.org/export/embed.html?bbox=${longNum - 0.005}%2C${latNum - 0.005}%2C${longNum + 0.005}%2C${latNum + 0.005}&layer=mapnik&marker=${latNum}%2C${longNum}`
    : '';

  const showImage = Boolean(reportData.imageUrl) && !imageFailed;
  const reportId = reportData._id || reportData.id || '';

  const handleUploadAfterPhoto = async (e) => {
    const inputEl = e.target;
    const file = inputEl.files?.[0];
    if (!file || !reportId) return;
    setUploadingProof(true);
    setActionMessage('');
    try {
      const url = await uploadImageToCloudinary(file);
      await updateDoc(doc(db, 'posts', reportId), {
        afterImageUrl: url,
        updatedAt: serverTimestamp(),
      });
      setReportData((prev) => ({ ...prev, afterImageUrl: url }));
      setActionMessage('تم رفع صورة ما بعد الإصلاح بنجاح');
    } catch (err) {
      setActionMessage(err.message || 'فشل رفع صورة ما بعد الإصلاح');
    } finally {
      setUploadingProof(false);
      if (inputEl) inputEl.value = '';
    }
  };

  const handleAssignEmployee = async (empId) => {
    if (!reportId) return;
    const emp = employees.find((item) => item.id === empId);
    setAssigning(true);
    setActionMessage('');
    try {
      await updateDoc(doc(db, 'posts', reportId), {
        assignedEmployeeId: emp ? emp.id : '',
        assignedEmployeeName: emp ? emp.name || '' : '',
        updatedAt: serverTimestamp(),
      });
      setReportData((prev) => ({
        ...prev,
        assignedEmployeeId: emp ? emp.id : '',
        assignedEmployeeName: emp ? emp.name || '' : '',
      }));
      setActionMessage(emp ? `تم تعيين ${emp.name}` : 'تم إلغاء التعيين');
    } catch {
      setActionMessage('فشل تحديث الموظف المسؤول');
    } finally {
      setAssigning(false);
    }
  };

  return (
    <div className="profile-wrapper-fullscreen" dir="rtl">
      <header className="profile-header-clean">
        <div className="header-titles">
          <h2>تفاصيل البلاغ</h2>
          <p>بيانات البلاغ المختار والموقع الجغرافي.</p>
        </div>
        <div className="header-actions-clean">
          <div className="user-avatar">
            <i className="fas fa-user avatar-icon"></i>
          </div>
        </div>
      </header>

      <div className="profile-content-grid">
        <div className="card-orange-info">
          <div className="avatar-large-wrapper">
            <div className="avatar-large-clean">
              {showImage ? (
                <img
                  src={reportData.imageUrl}
                  alt="متابعة البلاغ"
                  style={{
                    width: '100%',
                    maxHeight: '180px',
                    borderRadius: '12px',
                    objectFit: 'cover',
                  }}
                  onError={() => setImageFailed(true)}
                />
              ) : (
                <i
                  className="fas fa-file-alt avatar-icon"
                  style={{ fontSize: '4rem', color: '#ffffff', opacity: 0.7 }}
                ></i>
              )}
            </div>
          </div>

          <h2 className="emp-name">{geoDistrict}</h2>

          <div className="emp-details-grid">
            <div className="detail-item">
              <span className="label">حالة البلاغ:</span>
              <span className="value">
                {normalizeReportStatus(reportData.status)}
              </span>
            </div>
            <div className="detail-item">
              <span className="label">الحي / المنطقة:</span>
              <span className="value">{geoDistrict}</span>
            </div>
            <div className="detail-item">
              <span className="label">رقم البلاغ:</span>
              <span className="value">
                #{(reportData._id || reportData.id || '').toString().slice(-9)}
              </span>
            </div>
            {reportData.createdAt && (
              <div className="detail-item">
                <span className="label">تاريخ البلاغ:</span>
                <span className="value">
                  {formatReportDate(reportData.createdAt)}
                </span>
              </div>
            )}
            {reportData.department && (
              <div className="detail-item">
                <span className="label">الجهة المختصة:</span>
                <span className="value">{reportData.department}</span>
              </div>
            )}
            {reportData.severity && (
              <div className="detail-item">
                <span className="label">الخطورة:</span>
                <span className="value">
                  {reportData.severity === 'critical'
                    ? 'عاجلة'
                    : reportData.severity === 'low'
                      ? 'منخفضة'
                      : 'متوسطة'}
                </span>
              </div>
            )}
            <div className="detail-item">
              <span className="label">التأكيدات:</span>
              <span className="value">{reportData.upvotes || 1}</span>
            </div>
          </div>

          <div className="emp-tasks-clean">
            <h3>عنوان المشكلة</h3>
            <p style={{ padding: '10px', color: '#ffffff' }}>
              {translateReportTitle(reportData.title)}
            </p>
            {typeof reportData.description === 'string' &&
              reportData.description.trim() !== '' && (
                <p
                  style={{
                    padding: '4px 10px 10px',
                    color: 'rgba(255,255,255,0.9)',
                    fontSize: '12px',
                  }}
                >
                  {reportData.description}
                </p>
              )}
          </div>

          <div className="emp-tasks-clean">
            <h3>الموظف المسؤول</h3>
            <select
              value={reportData.assignedEmployeeId || ''}
              disabled={assigning}
              onChange={(e) => handleAssignEmployee(e.target.value)}
              style={{
                width: '100%',
                padding: '8px 10px',
                borderRadius: '8px',
                border: 'none',
                fontFamily: 'inherit',
                fontSize: '12px',
                marginTop: '6px',
              }}
            >
              <option value="">-- غير معين --</option>
              {employees.map((emp) => (
                <option key={emp.id} value={emp.id}>
                  {emp.name} ({emp.district})
                </option>
              ))}
            </select>
          </div>

          <div className="emp-tasks-clean">
            <h3>صورة بعد الإصلاح</h3>
            {reportData.afterImageUrl ? (
              <img
                src={reportData.afterImageUrl}
                alt="بعد الإصلاح"
                style={{
                  width: '100%',
                  maxHeight: '140px',
                  objectFit: 'cover',
                  borderRadius: '10px',
                  marginBottom: '8px',
                }}
              />
            ) : (
              <p style={{ fontSize: '11px', opacity: 0.9, marginBottom: '8px' }}>
                لم يتم رفع صورة بعد الإصلاح حتى الآن.
              </p>
            )}
            <label
              style={{
                display: 'inline-block',
                width: '100%',
                textAlign: 'center',
                padding: '8px 12px',
                background: 'rgba(255,255,255,0.2)',
                borderRadius: '8px',
                cursor: 'pointer',
                fontSize: '12px',
                fontWeight: 700,
              }}
            >
              {uploadingProof
                ? 'جاري الرفع...'
                : reportData.afterImageUrl
                  ? 'تحديث صورة بعد الإصلاح'
                  : 'رفع صورة بعد الإصلاح'}
              <input
                type="file"
                accept="image/*"
                onChange={handleUploadAfterPhoto}
                disabled={uploadingProof}
                style={{ display: 'none' }}
              />
            </label>
            {actionMessage && (
              <p style={{ fontSize: '11px', marginTop: '8px', textAlign: 'center' }}>
                {actionMessage}
              </p>
            )}
          </div>
        </div>

        <div className="card-map-container">
          <div className="map-wrapper">
            {hasCoords ? (
              <iframe
                title="موقع البلاغ الجغرافي"
                width="100%"
                height="100%"
                frameBorder="0"
                scrolling="no"
                marginHeight="0"
                marginWidth="0"
                src={mapUrl}
              ></iframe>
            ) : (
              <div className="no-map-data">
                لا توجد إحداثيات متوفرة لعرض الخريطة
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

export default Profile;