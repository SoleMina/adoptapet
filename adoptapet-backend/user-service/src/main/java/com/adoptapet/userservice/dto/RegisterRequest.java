package com.adoptapet.userservice.dto;

import java.time.LocalDate;

import com.adoptapet.userservice.model.IdentityDocumentType;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;

/** Used by public adopter registration and by the admin when creating a worker. */
@Data
public class RegisterRequest {

	@NotBlank
	@Size(max = 50)
	@Pattern(regexp = "[a-zA-Z0-9._-]+", message = "only letters, numbers, dot, dash and underscore")
	private String username;

	@NotBlank
	@Email
	@Size(max = 150)
	private String email;

	@NotBlank
	@Size(min = 8, max = 72)
	private String password;

	@NotBlank
	@Size(max = 100)
	private String firstName;

	@NotBlank
	@Size(max = 100)
	private String lastName;

	/** DNI, CE or PASSPORT; DNI when missing. */
	private IdentityDocumentType documentType;

	/** Number of the identity document (the field keeps its old name for the existing clients). */
	@NotBlank
	@Size(max = 12)
	private String dni;

	@NotNull
	@Past
	private LocalDate birthDate;

	@NotBlank
	@Pattern(regexp = "[0-9]{9}", message = "must have 9 digits")
	private String phone;

	@Size(max = 250)
	private String address;

	@AssertTrue(message = "does not match the document type: DNI 8 digits, CE 9 to 12 digits, passport 6 to 12 letters or digits")
	public boolean isDniValid() {
		return PersonRules.validDocument(documentType, dni);
	}

	@AssertTrue(message = "must be at least 18 years old")
	public boolean isAdult() {
		return PersonRules.adult(birthDate);
	}

	@AssertTrue(message = "is not a valid birth date (more than 120 years ago)")
	public boolean isBirthDatePlausible() {
		return PersonRules.plausibleAge(birthDate);
	}
}
