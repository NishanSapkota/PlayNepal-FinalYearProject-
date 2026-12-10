const rawApiBase = (import.meta.env.VITE_API_URL || '/api').trim().replace(/\/+$/, '');
export const API_BASE = rawApiBase.endsWith('/api') ? rawApiBase : `${rawApiBase}/api`;
export const BACKEND_ORIGIN = API_BASE === '/api' ? '' : API_BASE.replace(/\/api$/, '');

export const resolveMediaUrl = (url, fallbackUrl = '') => {
  if (!url || !url.trim()) {
    return fallbackUrl;
  }
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return url;
  }
  return `${BACKEND_ORIGIN}${url.startsWith('/') ? url : `/${url}`}`;
};

export const getStoredAuth = () => {
  try {
    const token = localStorage.getItem('playnepal_web_token');
    const user = JSON.parse(localStorage.getItem('playnepal_web_user') || 'null');
    return { token, user };
  } catch (e) {
    return { token: null, user: null };
  }
};

export const setStoredAuth = (token, user) => {
  if (token && user) {
    localStorage.setItem('playnepal_web_token', token);
    localStorage.setItem('playnepal_web_user', JSON.stringify(user));
  } else {
    localStorage.removeItem('playnepal_web_token');
    localStorage.removeItem('playnepal_web_user');
  }
};

export const apiFetch = async (endpoint, options = {}) => {
  const { token } = getStoredAuth();
  const headers = {
    ...(options.headers || {}),
  };

  if (token) {
    headers['Authorization'] = `Bearer ${token}`;
  }

  // Do not set Content-Type if sending FormData (browser sets boundary)
  if (!(options.body instanceof FormData) && !headers['Content-Type']) {
    headers['Content-Type'] = 'application/json';
  }

  const response = await fetch(`${API_BASE}${endpoint}`, {
    ...options,
    headers,
  });

  const data = await response.json().catch(() => ({}));

  if (!response.ok) {
    throw new Error(data.message || `Request failed with status ${response.status}`);
  }

  return data;
};
