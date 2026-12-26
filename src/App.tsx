import { Route, Routes } from 'react-router';
import RequireAdmin from './components/auth/RequireAdmin.tsx';
import RequireAuth from './components/auth/RequireAuth.tsx';
import PublicLayout from './components/PublicLayout.tsx';
import AdminInvitesPage from './pages/admin/AdminInvitesPage.tsx';
import AdminKitPage from './pages/admin/AdminKitPage.tsx';
import AdminKitsPage from './pages/admin/AdminKitsPage.tsx';
import AdminLibraryPage from './pages/admin/AdminLibraryPage.tsx';
import AdminPage from './pages/admin/AdminPage.tsx';
import AdminTypesPage from './pages/admin/AdminTypesPage.tsx';
import AdminUsersPage from './pages/admin/AdminUsersPage.tsx';
import GearListPage from './pages/gear/GearListPage.tsx';
import ItemFormPage from './pages/gear/ItemFormPage.tsx';
import ForgotPasswordPage from './pages/ForgotPasswordPage.tsx';
import HomePage from './pages/HomePage.tsx';
import KitDetailPage from './pages/kits/KitDetailPage.tsx';
import KitListPage from './pages/kits/KitListPage.tsx';
import NewKitPage from './pages/kits/NewKitPage.tsx';
import StartKitsPage from './pages/kits/StartKitsPage.tsx';
import NotFoundPage from './pages/NotFoundPage.tsx';
import ProfilePage from './pages/ProfilePage.tsx';
import ResetPasswordPage from './pages/ResetPasswordPage.tsx';
import SetupAgainPage from './pages/SetupAgainPage.tsx';
import SetupPage from './pages/SetupPage.tsx';
import SignInPage from './pages/SignInPage.tsx';
import SignUpPage from './pages/SignUpPage.tsx';
import NewTripPage from './pages/trips/NewTripPage.tsx';
import TripDetailPage from './pages/trips/TripDetailPage.tsx';
import TripListPage from './pages/trips/TripListPage.tsx';
import LocationsPage from './pages/locations/LocationsPage.tsx';
import MaintenancePage from './pages/maintenance/MaintenancePage.tsx';
import LogbookPage from './pages/logbook/LogbookPage.tsx';

export default function App() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route path="/" element={<HomePage />} />
        <Route path="/sign-in" element={<SignInPage />} />
        <Route path="/sign-up" element={<SignUpPage />} />
        <Route path="/forgot-password" element={<ForgotPasswordPage />} />
        <Route path="/reset-password" element={<ResetPasswordPage />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route path="/setup" element={<SetupPage />} />
        <Route path="/setup/again" element={<SetupAgainPage />} />
        <Route path="/profile" element={<ProfilePage />} />
        <Route path="/gear" element={<GearListPage />} />
        <Route path="/gear/new" element={<ItemFormPage />} />
        <Route path="/gear/:itemId" element={<ItemFormPage />} />
        <Route path="/kits" element={<KitListPage />} />
        <Route path="/kits/new" element={<NewKitPage />} />
        <Route path="/kits/start" element={<StartKitsPage />} />
        <Route path="/kits/:kitId" element={<KitDetailPage />} />
        <Route path="/trips" element={<TripListPage />} />
        <Route path="/trips/new" element={<NewTripPage />} />
        <Route path="/trips/:tripId" element={<TripDetailPage />} />
        <Route path="/locations" element={<LocationsPage />} />
        <Route path="/maintenance" element={<MaintenancePage />} />
        <Route path="/logbook" element={<LogbookPage />} />
        <Route element={<RequireAdmin />}>
          <Route path="/admin" element={<AdminPage />} />
          <Route path="/admin/users" element={<AdminUsersPage />} />
          <Route path="/admin/invites" element={<AdminInvitesPage />} />
          <Route path="/admin/types" element={<AdminTypesPage />} />
          <Route path="/admin/library" element={<AdminLibraryPage />} />
          <Route path="/admin/kits" element={<AdminKitsPage />} />
          <Route path="/admin/kits/:kitKey" element={<AdminKitPage />} />
        </Route>
      </Route>
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
