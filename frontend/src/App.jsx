import { Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { useAuth } from './context/AuthContext.jsx';
import AppLayout from './layouts/AppLayout.jsx';
import Login from './pages/Login.jsx';
import Dashboard from './pages/Dashboard.jsx';
import Branches from './pages/Branches.jsx';
import Students from './pages/Students.jsx';
import Faculty from './pages/Faculty.jsx';
import Courses from './pages/Courses.jsx';
import Attendance from './pages/Attendance.jsx';
import { LoadingState } from './components/ui.jsx';
import { canAccess, landingPath } from './utils/permissions.js';
import Notifications from './pages/Notifications.jsx';
function Protected({ children }) {
  const { user, booting } = useAuth();
  const loc = useLocation();
  if (booting) return <LoadingState label="Restoring session…" />;
  if (!user) return <Navigate to="/login" replace state={{ from: loc.pathname }} />;
  return children;
}

// Redirects to the user's own home if their role may not open this page.
function Allowed({ path, children }) {
  const { user } = useAuth();
  return canAccess(user.role, path) ? children : <Navigate to={landingPath(user.role)} replace />;
}

function Home() {
  const { user } = useAuth();
  return <Navigate to={user ? landingPath(user.role) : '/login'} replace />;
}

export default function App() {
  return (
    <Routes>
      <Route path="/login" element={<Login />} />
      <Route element={<Protected><AppLayout /></Protected>}>
        <Route path="/dashboard" element={<Allowed path="/dashboard"><Dashboard /></Allowed>} />
        <Route path="/branches" element={<Allowed path="/branches"><Branches /></Allowed>} />
        <Route path="/students" element={<Allowed path="/students"><Students /></Allowed>} />
        <Route path="/faculty" element={<Allowed path="/faculty"><Faculty /></Allowed>} />
        <Route path="/courses" element={<Allowed path="/courses"><Courses /></Allowed>} />
        <Route path="/attendance" element={<Allowed path="/attendance"><Attendance /></Allowed>} />
        <Route path="/notifications" element={<Allowed path="/notifications"><Notifications /></Allowed>} />
      </Route>
      <Route path="*" element={<Home />} />
    </Routes>
  );
}
