package com.adoptapet.userservice.dto;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Locale;

import com.adoptapet.userservice.model.IdentityDocumentType;

/** Rules shared by the requests that carry personal data (registration, worker creation, profile edit). */
public final class PersonRules {

	public static final int MIN_AGE = 18;
	public static final int MAX_AGE = 120;
	private static final ZoneId LIMA = ZoneId.of("America/Lima");

	private PersonRules() {
	}

	/** Missing type means DNI: older clients (the iOS app) do not send it. */
	public static IdentityDocumentType typeOrDefault(IdentityDocumentType type) {
		return type == null ? IdentityDocumentType.DNI : type;
	}

	/** Trimmed and upper case (passports may have letters). */
	public static String normalizeNumber(String number) {
		return number == null ? null : number.trim().toUpperCase(Locale.ROOT);
	}

	public static boolean validDocument(IdentityDocumentType type, String number) {
		if (number == null || number.isBlank()) {
			return true; // @NotBlank reports it
		}
		String value = normalizeNumber(number);
		return switch (typeOrDefault(type)) {
			case DNI -> value.matches("[0-9]{8}");
			case CE -> value.matches("[0-9]{9,12}");
			case PASSPORT -> value.matches("[A-Z0-9]{6,12}");
		};
	}

	public static boolean adult(LocalDate birthDate) {
		return birthDate == null || !birthDate.isAfter(LocalDate.now(LIMA).minusYears(MIN_AGE));
	}

	/** Rejects typos such as 0199-05-10. */
	public static boolean plausibleAge(LocalDate birthDate) {
		return birthDate == null || !birthDate.isBefore(LocalDate.now(LIMA).minusYears(MAX_AGE));
	}
}
