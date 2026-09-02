import React from 'react';
import ReactDOM from 'react-dom/client';
import { createBrowserRouter, RouterProvider } from 'react-router-dom';
import { routes } from './routes.jsx';
import './styles.css';

// Every real page lives under a language prefix, because the store listings
// need URLs that always come up in a known language — App Store Connect's
// privacy-policy field should point at /en/privacy and mean it. The bare
// paths redirect to whatever the browser reads, so a person typing the domain
// still lands somewhere sensible.
const router = createBrowserRouter(routes);

ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <RouterProvider router={router} />
  </React.StrictMode>,
);
