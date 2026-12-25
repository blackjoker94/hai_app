const MAX_IMAGE_BYTES = 10 * 1024 * 1024; // 10 MB

export const uploadImageToCloudinary = async (file) => {
  if (!file) {
    throw new Error('لم يتم اختيار صورة');
  }
  if (!file.type || !file.type.startsWith('image/')) {
    throw new Error('يرجى اختيار ملف صورة صالح (JPG, PNG, WEBP)');
  }
  if (file.size > MAX_IMAGE_BYTES) {
    throw new Error('حجم الصورة يجب ألا يتجاوز 10 ميجابايت');
  }

  const cloudName =
    (import.meta.env.VITE_CLOUDINARY_CLOUD_NAME || '').trim() || 'kf03vky3';
  const uploadPreset =
    (import.meta.env.VITE_CLOUDINARY_UPLOAD_PRESET || '').trim() || 'hai_preset';

  const formData = new FormData();
  formData.append('file', file);
  formData.append('upload_preset', uploadPreset);

  const response = await fetch(
    `https://api.cloudinary.com/v1_1/${cloudName}/image/upload`,
    {
      method: 'POST',
      body: formData,
    },
  );

  if (!response.ok) {
    throw new Error('تعذر رفع الصورة إلى السحابة، يرجى المحاولة مرة أخرى');
  }

  const data = await response.json();
  if (!data?.secure_url) {
    throw new Error('لم يتم استلام رابط الصورة من السحابة');
  }

  return data.secure_url;
};
