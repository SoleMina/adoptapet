import { ApplicationStatus, AppointmentStatus } from '@core/models/application';
import { AdoptionStatus, HealthStatus, Sex, SterilizationStatus } from '@core/models/pet';
import { DocumentType, Role } from '@core/models/user';

/** Visual tone of a status, mapped to the `--ap-color-*` tokens. */
export type Tone = 'success' | 'warning' | 'danger' | 'info' | 'sky' | 'neutral';

/** Spanish adjectives agree with the pet: "Sana" / "Sano". */
function bySex(sex: Sex | undefined, female: string, male: string): string {
  return sex === 'MALE' ? male : female;
}

/** Full name of the identity document, for selects and detail views. */
export const DOCUMENT_TYPE_LABEL: Record<DocumentType, string> = {
  DNI: 'DNI',
  CE: 'Carné de extranjería',
  PASSPORT: 'Pasaporte',
};

export const SEX_LABEL: Record<Sex, string> = { MALE: 'Macho', FEMALE: 'Hembra' };

export function adoptionStatusLabel(status: AdoptionStatus, sex?: Sex): string {
  switch (status) {
    case 'AVAILABLE':
      return 'Disponible';
    case 'RESERVED':
      return bySex(sex, 'Reservada', 'Reservado');
    case 'ADOPTED':
      return bySex(sex, 'Adoptada', 'Adoptado');
    case 'INACTIVE':
      return bySex(sex, 'Inactiva', 'Inactivo');
  }
}

export function healthStatusLabel(status: HealthStatus, sex?: Sex): string {
  switch (status) {
    case 'HEALTHY':
      return bySex(sex, 'Sana', 'Sano');
    case 'IN_TREATMENT':
      return 'En tratamiento';
    case 'NOT_FIT':
      return bySex(sex, 'No apta', 'No apto');
  }
}

export function sterilizationLabel(status: SterilizationStatus, sex?: Sex): string {
  switch (status) {
    case 'STERILIZED':
      return bySex(sex, 'Esterilizada', 'Esterilizado');
    case 'NOT_STERILIZED':
      return bySex(sex, 'No esterilizada', 'No esterilizado');
    case 'UNKNOWN':
      return 'Esterilización sin confirmar';
  }
}

export const ADOPTION_STATUS_TONE: Record<AdoptionStatus, Tone> = {
  AVAILABLE: 'success',
  RESERVED: 'info',
  ADOPTED: 'sky',
  INACTIVE: 'neutral',
};

export const HEALTH_STATUS_TONE: Record<HealthStatus, Tone> = {
  HEALTHY: 'success',
  IN_TREATMENT: 'warning',
  NOT_FIT: 'danger',
};

export const APPLICATION_STATUS_LABEL: Record<ApplicationStatus, string> = {
  PENDING: 'Pendiente',
  APPROVED: 'Aprobada',
  REJECTED: 'Rechazada',
  NO_SHOW: 'No se presentó',
  COMPLETED: 'Completada',
  CANCELLED: 'Cancelada',
};

export const APPLICATION_STATUS_TONE: Record<ApplicationStatus, Tone> = {
  PENDING: 'warning',
  APPROVED: 'success',
  REJECTED: 'danger',
  NO_SHOW: 'warning',
  COMPLETED: 'success',
  CANCELLED: 'neutral',
};

/** Material Symbols icon of each application status (badges). */
export const APPLICATION_STATUS_ICON: Record<ApplicationStatus, string> = {
  PENDING: 'schedule',
  APPROVED: 'check_circle',
  REJECTED: 'cancel',
  NO_SHOW: 'event_busy',
  COMPLETED: 'favorite',
  CANCELLED: 'block',
};

/** Species offered by the pet form. The backend stores the text as it is. */
export const SPECIES_OPTIONS = ['Perro', 'Gato', 'Conejo', 'Ave', 'Otro'];

/** Options of the adoption form. The backend stores the text as it is. */
export const HOUSING_TYPES = ['Casa', 'Casa con patio', 'Departamento', 'Habitación', 'Otro'];

export const APPOINTMENT_STATUS_LABEL: Record<AppointmentStatus, string> = {
  SCHEDULED: 'Programada',
  COMPLETED: 'Realizada',
  NO_SHOW: 'No asistió',
  CANCELLED: 'Cancelada',
};

export const ROLE_LABEL: Record<Role, string> = {
  ADMIN: 'Administrador',
  WORKER: 'Trabajador',
  ADOPTER: 'Adoptante',
};

export const ROLE_TONE: Record<Role, Tone> = {
  ADMIN: 'warning',
  WORKER: 'sky',
  ADOPTER: 'info',
};

/** Species is free text in the backend; the common English values are shown in Spanish. */
const SPECIES_ES: Record<string, string> = {
  dog: 'Perro',
  cat: 'Gato',
  rabbit: 'Conejo',
  bird: 'Ave',
};

export function speciesLabel(species: string): string {
  return SPECIES_ES[species.trim().toLowerCase()] ?? species;
}

/** "2 años", "1 año", "8 meses", "1 año y 3 meses". */
export function petAgeLabel(years: number, months: number): string {
  const y = years === 1 ? '1 año' : `${years} años`;
  const m = months === 1 ? '1 mes' : `${months} meses`;
  if (years > 0 && months > 0) return `${y} y ${m}`;
  if (years > 0) return y;
  return months > 0 ? m : 'Menos de 1 mes';
}
