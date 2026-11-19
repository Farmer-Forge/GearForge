import { Route, Routes } from 'react-router';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
