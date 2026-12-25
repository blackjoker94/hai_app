import React, { useEffect, useMemo, useRef, useState } from 'react';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import { translateReportTitle } from '../utils/reportUtils';

const SEVERITY_COLORS = {
  critical: '#e53935',
  medium: '#ed6b1f',
  low: '#28c76f',
};

const SEVERITY_LABELS = {
  critical: 'عاجلة',
  medium: 'متوسطة',
  low: 'منخفضة',
};

const CAIRO_CENTER = [30.0444, 31.2357];

const CityIssueMap = ({ posts = [], onSelectReport }) => {
  const containerRef = useRef(null);
  const mapRef = useRef(null);
  const layerRef = useRef(null);
  const onSelectRef = useRef(onSelectReport);
  const [categoryFilter, setCategoryFilter] = useState('all');
  const [severityFilter, setSeverityFilter] = useState('all');

  useEffect(() => {
    onSelectRef.current = onSelectReport;
  }, [onSelectReport]);

  const filteredPosts = useMemo(() => {
    return posts.filter((post) => {
      const rawLat = post?.location?.lat;
      const rawLng = post?.location?.long;
      if (
        rawLat === null ||
        rawLat === undefined ||
        rawLat === '' ||
        rawLng === null ||
        rawLng === undefined ||
        rawLng === ''
      ) {
        return false;
      }
      const lat = Number(rawLat);
      const lng = Number(rawLng);
      if (
        !Number.isFinite(lat) ||
        !Number.isFinite(lng) ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180
      ) {
        return false;
      }

      const cat = String(post?.title || '').trim().toLowerCase();
      const sev = String(post?.severity || 'medium').trim().toLowerCase();

      const matchCat = categoryFilter === 'all' || cat === categoryFilter;
      const matchSev = severityFilter === 'all' || sev === severityFilter;
      return matchCat && matchSev;
    });
  }, [posts, categoryFilter, severityFilter]);

  useEffect(() => {
    if (!containerRef.current || mapRef.current) return;

    const map = L.map(containerRef.current, {
      center: CAIRO_CENTER,
      zoom: 11,
      scrollWheelZoom: false,
    });

    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap contributors',
      maxZoom: 19,
    }).addTo(map);

    layerRef.current = L.layerGroup().addTo(map);
    mapRef.current = map;

    return () => {
      map.remove();
      mapRef.current = null;
      layerRef.current = null;
    };
  }, []);

  useEffect(() => {
    const map = mapRef.current;
    const layer = layerRef.current;
    if (!map || !layer) return;

    layer.clearLayers();
    const bounds = [];

    filteredPosts.forEach((post) => {
      const lat = Number(post.location.lat);
      const lng = Number(post.location.long);
      const sev = String(post.severity || 'medium').trim().toLowerCase();
      const color = SEVERITY_COLORS[sev] || SEVERITY_COLORS.medium;

      const marker = L.circleMarker([lat, lng], {
        radius: sev === 'critical' ? 10 : 8,
        color: '#ffffff',
        weight: 2,
        fillColor: color,
        fillOpacity: 0.9,
      });

      const popup = document.createElement('div');
      popup.dir = 'rtl';
      popup.style.minWidth = '180px';
      popup.style.fontFamily = "'Tajawal', sans-serif";

      const titleEl = document.createElement('div');
      titleEl.style.fontWeight = '700';
      titleEl.style.marginBottom = '4px';
      titleEl.textContent = translateReportTitle(post.title);
      popup.appendChild(titleEl);

      if (post.district) {
        const distEl = document.createElement('div');
        distEl.style.fontSize = '12px';
        distEl.style.color = '#555';
        distEl.textContent = `الحي: ${post.district}`;
        popup.appendChild(distEl);
      }

      const metaEl = document.createElement('div');
      metaEl.style.fontSize = '12px';
      metaEl.style.marginTop = '4px';
      metaEl.style.color = color;
      metaEl.textContent = `الخطورة: ${SEVERITY_LABELS[sev] || 'متوسطة'} · تأكيدات: ${post.upvotes || 1}`;
      popup.appendChild(metaEl);

      if (typeof onSelectRef.current === 'function') {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.textContent = 'عرض التفاصيل';
        btn.style.marginTop = '8px';
        btn.style.padding = '4px 10px';
        btn.style.border = 'none';
        btn.style.borderRadius = '6px';
        btn.style.background = '#ed6b1f';
        btn.style.color = '#fff';
        btn.style.cursor = 'pointer';
        btn.style.fontFamily = 'inherit';
        btn.style.fontSize = '12px';
        btn.addEventListener('click', () => {
          onSelectRef.current(post);
        });
        popup.appendChild(btn);
      }

      marker.bindPopup(popup);
      marker.addTo(layer);
      bounds.push([lat, lng]);
    });

    if (bounds.length === 1) {
      map.setView(bounds[0], 14);
    } else if (bounds.length > 1) {
      map.fitBounds(bounds, { padding: [32, 32], maxZoom: 15 });
    }
  }, [filteredPosts]);

  return (
    <div
      style={{
        background: '#fff',
        borderRadius: '18px',
        padding: '16px',
        marginBottom: '24px',
        boxShadow: '0 4px 15px rgba(0, 0, 0, 0.04)',
        border: '1px solid #f0f0f0',
      }}
    >
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          flexWrap: 'wrap',
          gap: '10px',
          marginBottom: '12px',
        }}
      >
        <div style={{ display: 'flex', gap: '6px', flexWrap: 'wrap' }}>
          {[
            ['all', 'الكل'],
            ['trash', 'قمامة'],
            ['flood', 'فيضان / صرف'],
            ['road', 'طرق'],
          ].map(([val, label]) => (
            <button
              key={val}
              type="button"
              onClick={() => setCategoryFilter(val)}
              className={`modern-filter-btn ${categoryFilter === val ? 'active' : ''}`}
              style={{ padding: '4px 12px', fontSize: '12px' }}
            >
              {label}
            </button>
          ))}
        </div>

        <select
          value={severityFilter}
          onChange={(e) => setSeverityFilter(e.target.value)}
          style={{
            padding: '5px 10px',
            borderRadius: '10px',
            border: '1px solid #ddd',
            fontFamily: 'inherit',
            fontSize: '12px',
          }}
        >
          <option value="all">كل درجات الخطورة</option>
          <option value="critical">عاجلة</option>
          <option value="medium">متوسطة</option>
          <option value="low">منخفضة</option>
        </select>
      </div>

      <div
        ref={containerRef}
        style={{
          height: '320px',
          width: '100%',
          borderRadius: '12px',
          overflow: 'hidden',
          zIndex: 0,
        }}
      />

      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          marginTop: '10px',
          fontSize: '12px',
          color: '#555',
          flexWrap: 'wrap',
          gap: '8px',
        }}
      >
        <span>عدد البلاغات النشطة على الخريطة: {filteredPosts.length}</span>
        <div style={{ display: 'flex', gap: '12px' }}>
          <span>
            <span style={{ color: SEVERITY_COLORS.critical }}>●</span> عاجلة
          </span>
          <span>
            <span style={{ color: SEVERITY_COLORS.medium }}>●</span> متوسطة
          </span>
          <span>
            <span style={{ color: SEVERITY_COLORS.low }}>●</span> منخفضة
          </span>
        </div>
      </div>
    </div>
  );
};

export default CityIssueMap;
