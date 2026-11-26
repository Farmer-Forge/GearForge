import { Navigate, Outlet } from 'react-router';
import { useAccount } from '../../auth/account.ts';

// Every /admin page: anyone who isn't an app admin goes to My gear. The
// gear.admin_* functions check again on the server, so this only keeps the
// pages out of sight.
export default function RequireAdmin() {
  const { isAdmin } = useAccount();
  if (!isAdmin) return <Navigate to="/gear" replace />;
  return <Outlet />;
}
