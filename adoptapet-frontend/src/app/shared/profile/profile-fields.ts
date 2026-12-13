import { Component, input } from '@angular/core';
import { ReactiveFormsModule } from '@angular/forms';
import { DOCUMENT_TYPE_LABEL } from '@core/i18n/labels';
import { DocumentType } from '@core/models/user';
import { FieldError } from '@shared/components/field-error/field-error';
import { DOCUMENT_RULES, maxAdultBirthDate, minBirthDate } from '@shared/validators/validators';
import { ProfileForm } from './profile-editor';

/**
 * The editable personal data of "Mi perfil" (names, email, identity document, birth date, phone, address).
 * `emailFirst` puts the email before the names, as in the staff design.
 */
@Component({
  selector: 'app-profile-fields',
  imports: [ReactiveFormsModule, FieldError],
  templateUrl: './profile-fields.html',
  styles: `
    .email-first .field--email {
      order: -1;
    }

    .field--wide {
      grid-column: 1 / -1;
    }

    .optional {
      font-weight: 400;
      color: var(--ap-color-text-muted);
    }
  `,
})
export class ProfileFields {
  readonly form = input.required<ProfileForm>();
  readonly emailFirst = input(false);
  /** false when the page shows the email somewhere else (account section of the user form). */
  readonly showEmail = input(true);

  /** The newest allowed birth date (18 years ago), for the date picker. */
  protected readonly maxBirthDate = maxAdultBirthDate();
  protected readonly minBirthDate = minBirthDate();

  protected readonly documentTypes = Object.keys(DOCUMENT_RULES) as DocumentType[];
  protected readonly documentLabel = DOCUMENT_TYPE_LABEL;

  protected documentRule(type: DocumentType) {
    return DOCUMENT_RULES[type] ?? DOCUMENT_RULES.DNI;
  }
}
