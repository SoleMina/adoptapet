/**
 * Angular local (ng serve) contra el backend publicado en Oracle Cloud.
 * Uso: npm start -- --configuration oracle
 * El gateway de Oracle acepta CORS desde http://localhost:4200.
 */
export const environment = {
  production: false,
  apiUrl: 'https://148-116-104-143.sslip.io/api',
  apiOrigin: 'https://148-116-104-143.sslip.io',
};
