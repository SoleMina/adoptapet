package com.adoptapet.adoptionservice.pdf;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;

import com.adoptapet.adoptionservice.model.ApplicationStatus;

/** Spanish texts of the PDFs: the API keeps its enums in English, the documents people sign do not. */
final class PdfTexts {

	private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("dd/MM/yyyy");

	private PdfTexts() {
	}

	static String date(LocalDate date) {
		return date == null ? "" : date.format(DATE);
	}

	static String sex(String sex) {
		if ("MALE".equals(sex)) {
			return "Macho";
		}
		return "FEMALE".equals(sex) ? "Hembra" : value(sex);
	}

	/** Adjectives agree with the pet: "Sana" / "Sano". */
	static String healthStatus(String status, String sex) {
		boolean male = "MALE".equals(sex);
		if (status == null) {
			return "";
		}
		return switch (status) {
			case "HEALTHY" -> male ? "Sano" : "Sana";
			case "IN_TREATMENT" -> "En tratamiento";
			case "NOT_FIT" -> male ? "No apto" : "No apta";
			default -> status;
		};
	}

	/** For totals of several pets ("la mascota"), so always feminine. */
	static String adoptionStatus(String status) {
		if (status == null) {
			return "-";
		}
		return switch (status) {
			case "AVAILABLE" -> "Disponible";
			case "RESERVED" -> "Reservada";
			case "ADOPTED" -> "Adoptada";
			case "INACTIVE" -> "Inactiva";
			default -> status;
		};
	}

	static String applicationStatus(ApplicationStatus status) {
		return switch (status) {
			case PENDING -> "Pendiente";
			case APPROVED -> "Aprobada";
			case REJECTED -> "Rechazada";
			case NO_SHOW -> "No se presentó";
			case COMPLETED -> "Completada";
			case CANCELLED -> "Cancelada";
		};
	}

	/** "2 años", "1 año y 3 meses", "5 meses". */
	static String age(Integer years, Integer months) {
		int y = years == null ? 0 : years;
		int m = months == null ? 0 : months;
		String yearsText = y == 1 ? "1 año" : y + " años";
		String monthsText = m == 1 ? "1 mes" : m + " meses";
		if (y == 0) {
			return monthsText;
		}
		return m == 0 ? yearsText : yearsText + " y " + monthsText;
	}

	static String value(Object value) {
		return value == null ? "" : String.valueOf(value);
	}
}
