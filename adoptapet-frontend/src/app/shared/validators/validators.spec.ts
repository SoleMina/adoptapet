import { FormControl, FormGroup } from '@angular/forms';
import { AppValidators, maxAdultBirthDate, minBirthDate } from './validators';

describe('AppValidators', () => {
  it('computes the birth date limits from the Lima date', () => {
    expect(maxAdultBirthDate('2026-12-13')).toBe('2008-12-13');
    expect(minBirthDate('2026-12-13')).toBe('1906-12-13');
  });

  it('accepts only birth dates between 18 and 120 years ago', () => {
    const check = (value: string) => AppValidators.adult(new FormControl(value, { nonNullable: true }));
    expect(check(maxAdultBirthDate())).toBeNull();
    expect(check('2020-01-01')).toEqual({ adult: true });
    expect(check(new Date().toISOString().slice(0, 10))).toEqual({ adult: true });
    expect(check('0199-05-10')).toEqual({ birthDate: true });
    expect(check('')).toBeNull();
  });

  it('checks the document number against its type', () => {
    const group = new FormGroup(
      { documentType: new FormControl('DNI'), dni: new FormControl('12345678') },
      { validators: AppValidators.documentNumber('documentType', 'dni') },
    );
    expect(group.controls.dni.errors).toBeNull();

    group.controls.documentType.setValue('CE');
    expect(group.controls.dni.errors?.['document']).toContain('carné de extranjería');

    group.controls.dni.setValue('001234567');
    expect(group.controls.dni.errors).toBeNull();

    group.controls.documentType.setValue('PASSPORT');
    group.controls.dni.setValue('AB12345');
    expect(group.controls.dni.errors).toBeNull();
    group.controls.dni.setValue('AB-1');
    expect(group.controls.dni.errors?.['document']).toContain('pasaporte');
  });

  it('rejects blank text and decimals', () => {
    expect(AppValidators.notBlank(new FormControl('   '))).toEqual({ required: true });
    expect(AppValidators.notBlank(new FormControl(' Luna '))).toBeNull();
    expect(AppValidators.integer(new FormControl(2.5))).toEqual({ integer: true });
    expect(AppValidators.integer(new FormControl(3))).toBeNull();
  });

  it('requires a pet of at least 1 month', () => {
    const group = new FormGroup(
      { ageYears: new FormControl(0), ageMonths: new FormControl(0) },
      { validators: AppValidators.minPetAge('ageYears', 'ageMonths') },
    );
    expect(group.controls.ageMonths.errors).toEqual({ petAge: true });
    group.controls.ageMonths.setValue(2);
    expect(group.controls.ageMonths.errors).toBeNull();
  });
});
