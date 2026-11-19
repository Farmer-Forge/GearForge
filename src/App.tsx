import { Route, Routes } from 'react-router';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';
import NewTripPage from './pages/trips/NewTripPage.tsx';
import TripDetailPage from './pages/trips/TripDetailPage.tsx';
import TripListPage from './pages/trips/TripListPage.tsx';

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
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
        <Route path="/trips" element={<TripListPage />} />
        <Route path="/trips/new" element={<NewTripPage />} />
        <Route path="/trips/:tripId" element={<TripDetailPage />} />
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
