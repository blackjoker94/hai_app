import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import './Login.css';

const Login = () => {
  const [identifier, setIdentifier] = useState('');
  const [password, setPassword] = useState('');
  const [rememberMe, setRememberMe] = useState(false);
  const [error, setError] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const { login } = useAuth();
  const navigate = useNavigate();

  const handleLogin = async (e) => {
    e.preventDefault();
    setError('');
    setIsLoading(true);

    try {
      await login(identifier, password, rememberMe);
      navigate('/', { replace: true });
    } catch (err) {
      console.error('Login error:', err);
      if (err.code === 'auth/not-admin') {
        setError('عفواً، ليس لديك صلاحية الوصول للوحة التحكم');
      } else if (
        err.code === 'auth/user-not-found' ||
        err.code === 'auth/wrong-password' ||
        err.code === 'auth/invalid-credential'
      ) {
        setError('بيانات الدخول غير صحيحة');
      } else if (err.code === 'auth/invalid-email') {
        setError('صيغة البريد الإلكتروني غير صحيحة');
      } else if (err.code === 'auth/too-many-requests') {
        setError('تم حظر المحاولات مؤقتاً لكثرة المحاولات الخاطئة. حاول لاحقاً');
      } else if (err.code === 'auth/network-request-failed') {
        setError('تعذر الاتصال بالخادم، يرجى التحقق من اتصالك بالإنترنت');
      } else {
        setError('حدث خطأ أثناء تسجيل الدخول، يرجى المحاولة مرة أخرى');
      }
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="login-page-wrapper">
      <div className="login-card">
        <h1>مرحباً بك !</h1>
        <p>يرجى تسجيل الدخول في نظام حي لتتمكن من العمل في النظام</p>

        {error && <p style={{ color: 'red', marginBottom: '10px', fontSize: '14px' }}>{error}</p>}

        <form onSubmit={handleLogin}>
          <div className="field-container">
            <label>البريد الإلكتروني</label>
            <input 
              type="email" 
              placeholder="ادخل البريد الإلكتروني الخاص بك...." 
              value={identifier}
              onChange={(e) => setIdentifier(e.target.value)}
              required
            />
          </div>

          <div className="field-container">
            <label>ادخل كلمه السر الخاصه بك....</label>
            <input 
              type="password" 
              placeholder="ادخل كلمه السر الخاصه بك...." 
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
            />
          </div>

          <button type="submit" className="login-action-btn" disabled={isLoading}>
            {isLoading ? 'جاري التحقق...' : 'تسجيل الدخول'}
          </button>

          <div className="remember-option">
             <label htmlFor="remember">تذكرني لاحقاً</label>
             <input
               type="checkbox"
               id="remember"
               checked={rememberMe}
               onChange={(e) => setRememberMe(e.target.checked)}
             />
          </div>
        </form>
      </div>
    </div>
  );
};

export default Login;