import { AbstractControl, ValidationErrors, ValidatorFn, Validators } from '@angular/forms';
import { DocumentType } from '@core/models/user';
import { limaToday } from '@shared/utils/lima-date';

// Same rules as the backend DTOs, so most mistakes are caught before the request.

export const USERNAME_PATTERN = /^[a-zA-Z0-9._-]+$/;

/** Minimum age to have an account (adopters and staff). */
export const MIN_AGE = 18;
/** Older birth dates are typos (0199-05-10, 1850-01-01). */
export const MAX_AGE = 120;

/** Format of each identity document. */
export const DOCUMENT_RULES: Record<
  DocumentType,
  { pattern: RegExp; maxLength: number; numeric: boolean; message: string }
> = {
  DNI: { pattern: /^\d{8}$/, maxLength: 8, numeric: true, message: 'El DNI debe tener 8 dígitos' },
  CE: {
    pattern: /^\d{9,12}$/,
    maxLength: 12,
    numeric: true,
    message: 'El carné de extranjería debe tener de 9 a 12 dígitos',
  },
  PASSPORT: {
    pattern: /^[A-Za-z0-9]{6,12}$/,
    maxLength: 12,
    numeric: false,
    message: 'El pasaporte debe tener de 6 a 12 letras o números',
  },
};

/** Newest birth date of someone who is already 18 in Peru (yyyy-MM-dd), for validation and date pickers. */
export function maxAdultBirthDate(today = limaToday()): string {
  return yearsBefore(today, MIN_AGE);
}

/** Oldest accepted birth date (120 years ago). */
export function minBirthDate(today = limaToday()): string {
  return yearsBefore(today, MAX_AGE);
}

function yearsBefore(date: string, years: number): string {
  return `${String(Number(date.slice(0, 4)) - years).padStart(4, '0')}${date.slice(4)}`;
}

export const AppValidators = {
  /** 9 digits. */
  phone: Validators.pattern(/^\d{9}$/),

  username: Validators.pattern(USERNAME_PATTERN),

  /** yyyy-MM-dd of someone who is at least 18 and at most 120 years old. */
  adult(control: AbstractControl<string>): ValidationErrors | null {
    if (!control.value) return null;
    if (control.value < minBirthDate()) return { birthDate: true };
    return control.value <= maxAdultBirthDate() ? null : { adult: true };
  },

  /** Like `required`, but spaces alone do not count (the backend uses @NotBlank). */
  notBlank(control: AbstractControl<string | null>): ValidationErrors | null {
    return String(control.value ?? '').trim() ? null : { required: true };
  },

  /** Whole numbers only: number inputs accept 2.5 and the backend expects an Integer. */
  integer(control: AbstractControl<number | string | null>): ValidationErrors | null {
    const value = control.value;
    if (value === null || value === '') return null;
    return Number.isInteger(Number(value)) ? null : { integer: true };
  },

  /**
   * Group validator: checks the document number against the selected type and marks `numberField`
   * with `document` (its message) when they do not match. It runs again when the type changes.
   */
  documentNumber(typeField: string, numberField: string): ValidatorFn {
    return (group) => {
      const numberControl = group.get(numberField);
      if (!numberControl) return null;
      const rule = DOCUMENT_RULES[group.get(typeField)?.value as DocumentType] ?? DOCUMENT_RULES.DNI;

      const { document, ...otherErrors } = numberControl.errors ?? {};
      const value = String(numberControl.value ?? '').trim();
      const wrong = !!value && !rule.pattern.test(value);
      if (wrong && document !== rule.message) {
        numberControl.setErrors({ ...otherErrors, document: rule.message });
      } else if (!wrong && document) {
        numberControl.setErrors(Object.keys(otherErrors).length ? otherErrors : null);
      }
      return null;
    };
  },

  /** Group validator: a pet is at least 1 month old (marks `monthsField` with `petAge`). */
  minPetAge(yearsField: string, monthsField: string): ValidatorFn {
    return (group) => {
      const years = Number(group.get(yearsField)?.value ?? 0);
      const monthsControl = group.get(monthsField);
      if (!monthsControl) return null;
      const { petAge, ...otherErrors } = monthsControl.errors ?? {};
      const tooYoung = years * 12 + Number(monthsControl.value ?? 0) < 1;
      if (tooYoung && !petAge) {
        monthsControl.setErrors({ ...otherErrors, petAge: true });
      } else if (!tooYoung && petAge) {
        monthsControl.setErrors(Object.keys(otherErrors).length ? otherErrors : null);
      }
      return null;
    };
  },

  /**
   * Group validator: marks `target` with `mismatch` when it differs from `source`
   * (the error lives on the confirmation field, where the user sees it).
   */
  matchFields(source: string, target: string): ValidatorFn {
    return (group) => {
      const sourceControl = group.get(source);
      const targetControl = group.get(target);
      if (!sourceControl || !targetControl) return null;

      const { mismatch, ...otherErrors } = targetControl.errors ?? {};
      const differs = !!targetControl.value && sourceControl.value !== targetControl.value;
      if (differs && !mismatch) {
        targetControl.setErrors({ ...otherErrors, mismatch: true });
      } else if (!differs && mismatch) {
        targetControl.setErrors(Object.keys(otherErrors).length ? otherErrors : null);
      }
      return null;
    };
  },
};

/** Spanish message for the first error of a control. */
export function errorMessage(errors: ValidationErrors | null): string | null {
  if (!errors) return null;
  if (errors['server']) return errors['server'] as string;
  if (errors['required']) return 'Este campo es obligatorio';
  if (errors['email']) return 'Ingresa un correo válido';
  if (errors['minlength'])
    return `Debe tener al menos ${errors['minlength'].requiredLength} caracteres`;
  if (errors['maxlength']) return `Máximo ${errors['maxlength'].requiredLength} caracteres`;
  if (errors['min']) return `Debe ser mayor o igual a ${errors['min'].min}`;
  if (errors['max']) return `Debe ser menor o igual a ${errors['max'].max}`;
  if (errors['adult']) return `Debe ser mayor de ${MIN_AGE} años`;
  if (errors['birthDate']) return 'Ingresa una fecha de nacimiento válida';
  if (errors['integer']) return 'Ingresa un número entero';
  if (errors['petAge']) return 'La mascota debe tener al menos 1 mes de edad';
  if (errors['dateRange']) return errors['dateRange'] as string;
  if (errors['document']) return errors['document'] as string;
  if (errors['mismatch']) return 'Las contraseñas no coinciden';
  if (errors['pattern']) return patternMessage(String(errors['pattern'].requiredPattern));
  return 'Valor no válido';
}

function patternMessage(pattern: string): string {
  if (pattern.includes('{8}')) return 'Debe tener 8 dígitos';
  if (pattern.includes('{9}')) return 'Debe tener 9 dígitos';
  if (pattern === String(USERNAME_PATTERN))
    return 'Solo letras, números, punto, guion y guion bajo';
  return 'Formato no válido';
}
