package com.adoptapet.adoptionservice.client;

import java.time.LocalDate;

import lombok.Data;

/** The fields adoption-service reads from user-service. */
@Data
public class UserInfo {

	private Long id;
	private String username;
	private String email;
	private String role;
	private Boolean active;
	private String firstName;
	private String lastName;
	/** DNI, CE or PASSPORT (user-service sends DNI for older rows). */
	private String documentType;
	private String dni;
	private LocalDate birthDate;
	private String phone;
	private String address;

	/** Label of the identity document for the act PDF. */
	public String getDocumentLabel() {
		if ("CE".equals(documentType)) {
			return "Carné de extranjería";
		}
		if ("PASSPORT".equals(documentType)) {
			return "Pasaporte";
		}
		return "DNI";
	}

	public String getFullName() {
		return ((firstName == null ? "" : firstName) + " " + (lastName == null ? "" : lastName)).trim();
	}
}
