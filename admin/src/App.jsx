import { useEffect, useState } from 'react'
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { currentSession, onSessionChange } from './api.js'
import Layout from './Layout.jsx'
import Login from './pages/Login.jsx'
import Dashboard from './pages/Dashboard.jsx'
import Users from './pages/Users.jsx'
import UserDetail from './pages/UserDetail.jsx'
import Giftboxes from './pages/Giftboxes.jsx'
import GiftboxDetail from './pages/GiftboxDetail.jsx'
import Reports from './pages/Reports.jsx'
import ReportDetail from './pages/ReportDetail.jsx'
import Announcements from './pages/Announcements.jsx'
import Settings from './pages/Settings.jsx'
import Audit from './pages/Audit.jsx'

export default function App() {
  const [session, setSession] = useState(currentSession())

  useEffect(() => onSessionChange(setSession), [])

  if (!session) return <Login />

  return (
    <BrowserRouter>
      <Routes>
        <Route element={<Layout />}>
          <Route index element={<Dashboard />} />
          <Route path="users" element={<Users />} />
          <Route path="users/:id" element={<UserDetail />} />
          <Route path="giftboxes" element={<Giftboxes />} />
          <Route path="giftboxes/:id" element={<GiftboxDetail />} />
          <Route path="reports" element={<Reports />} />
          <Route path="reports/:id" element={<ReportDetail />} />
          <Route path="announcements" element={<Announcements />} />
          <Route path="settings" element={<Settings />} />
          <Route path="audit" element={<Audit />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </BrowserRouter>
  )
}
