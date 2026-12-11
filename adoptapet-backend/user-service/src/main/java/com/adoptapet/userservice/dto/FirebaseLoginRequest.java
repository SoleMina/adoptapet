package com.adoptapet.userservice.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;

/**
 * Sign-in from the iOS app with Firebase Auth. The names (and optionally the username) are only used the first time,
 * to create the ADOPTER account linked to the Firebase uid.
 */
@Data
public class FirebaseLoginRequest {

	@NotBlank
	private String idToken;

	@Size(max = 50)
	@Pattern(regexp = "[a-zA-Z0-9._-]*", message = "only letters, numbers, dot, dash and underscore")
	private String username;

	@Size(max = 100)
	private String firstName;

	@Size(max = 100)
	private String lastName;
}
