export const parseFirestoreDate = (ts) => {
  if (ts === null || ts === undefined || ts === '') return null;
  if (typeof ts?.toDate === 'function') {
    const d = ts.toDate();
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (typeof ts === 'object') {
    const seconds =
      typeof ts.seconds === 'number'
        ? ts.seconds
        : typeof ts._seconds === 'number'
          ? ts._seconds
          : null;
    if (seconds !== null) {
      const d = new Date(seconds * 1000);
      return Number.isNaN(d.getTime()) ? null : d;
    }
    return null;
  }
  if (ts instanceof Date) {
    return Number.isNaN(ts.getTime()) ? null : ts;
  }
  const d = new Date(ts);
  return Number.isNaN(d.getTime()) ? null : d;
};

export const formatReportDate = (ts) => {
  const date = parseFirestoreDate(ts);
  return date ? date.toLocaleDateString('ar-EG') : 'غير متاح';
};

export const translateReportTitle = (title) => {
  const raw = typeof title === 'string' ? title.trim() : '';
  if (!raw) return 'بدون عنوان';

  switch (raw.toLowerCase()) {
    case 'trash':
      return 'مشكلة القمامة في الحي';
    case 'flood':
      return 'مشكلة الصرف الصحي في الحي';
    case 'road':
      return 'مشكلة في الطريق في الحي';
    default:
      return raw;
  }
};

export const isCompletedStatus = (status) => {
  const s = typeof status === 'string' ? status.trim() : '';
  return s === 'تم التصليح' || s === 'تم حل المشكلة يا بطل';
};

export const normalizeReportStatus = (status) => {
  const s = typeof status === 'string' ? status.trim() : '';
  if (isCompletedStatus(s)) return 'تم التصليح';
  if (s === 'تحت التصليح') return 'تحت التصليح';
  return 'قيد المراجعه';
};

export const serializeReportForNavigation = (report) => {
  if (!report || typeof report !== 'object') return report;
  const createdAt = parseFirestoreDate(report.createdAt);
  const updatedAt = parseFirestoreDate(report.updatedAt);

  return {
    ...report,
    createdAt: createdAt ? createdAt.toISOString() : null,
    updatedAt: updatedAt ? updatedAt.toISOString() : null,
  };
};
