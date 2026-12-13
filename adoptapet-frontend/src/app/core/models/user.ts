export type Role = 'ADMIN' | 'WORKER' | 'ADOPTER';

/** Identity document: DNI for Peruvians, carné de extranjería or passport for foreigners. */
export type DocumentType = 'DNI' | 'CE' | 'PASSPORT';

/** POST /auth/register (adopter) and POST /users/workers (admin). */
export interface RegisterRequest {
  username: string;
  email: string;
  password: string;
  firstName: string;
  lastName: string;
  documentType: DocumentType;
  /** Number of the identity document (the field keeps its old name). */
  dni: string;
  /** yyyy-MM-dd */
  birthDate: string;
  phone: string;
  address?: string;
}

/** PUT /users/me and PUT /users/{id}. Username, role and password are not editable here. */
export type UpdateUserRequest = Omit<RegisterRequest, 'username' | 'password'>;

export interface LoginRequest {
  username: string;
  password: string;
}

export interface UserResponse {
  id: number;
  username: string;
  email: string;
  role: Role;
  active: boolean;
  /** Why the account was deactivated (inactive accounts only). */
  deactivationReason: string | null;
  firstName: string;
  lastName: string;
  documentType: DocumentType;
  dni: string;
  birthDate: string;
  phone: string;
  address: string | null;
  createdAt: string;
}

export interface AuthResponse {
  token: string;
  tokenType: string;
  /** Token lifetime in milliseconds. */
  expiresIn: number;
  user: UserResponse;
}
