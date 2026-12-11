package com.adoptapet.userservice.service;

import java.util.Locale;
import java.util.UUID;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.adoptapet.shared.exception.ApiException;
import com.adoptapet.shared.security.JwtService;
import com.adoptapet.userservice.dto.AuthResponse;
import com.adoptapet.userservice.dto.FirebaseLoginRequest;
import com.adoptapet.userservice.dto.LoginRequest;
import com.adoptapet.userservice.dto.RegisterRequest;
import com.adoptapet.userservice.dto.UserResponse;
import com.adoptapet.userservice.model.Role;
import com.adoptapet.userservice.model.User;
import com.adoptapet.userservice.repository.UserRepository;
import com.adoptapet.userservice.service.FirebaseTokenVerifier.FirebaseIdentity;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class AuthService {

	private final UserRepository repository;
	private final UserService userService;
	private final PasswordEncoder passwordEncoder;
	private final JwtService jwtService;
	private final FirebaseTokenVerifier firebaseVerifier;

	/** Public registration always creates an ADOPTER, whatever the client sends. */
	public UserResponse register(RegisterRequest request) {
		return userService.create(request, Role.ADOPTER);
	}

	@Transactional(readOnly = true)
	public AuthResponse login(LoginRequest request) {
		User user = repository.findByUsername(request.getUsername().toLowerCase(Locale.ROOT))
				.orElseThrow(() -> ApiException.unauthorized("Invalid credentials"));

		if (!passwordEncoder.matches(request.getPassword(), user.getPassword())) {
			throw ApiException.unauthorized("Invalid credentials");
		}
		return issueToken(user);
	}

	/**
	 * iOS app: the user signs in (or registers) with Firebase Auth and sends its ID token. The token is exchanged for
	 * the usual AdoptaPet JWT, so the rest of the backend does not change.
	 * 1. Known Firebase uid: sign in.
	 * 2. Email of an existing adopter: linked only if Firebase says the email is verified.
	 * 3. Otherwise a new ADOPTER is created (first and last name required).
	 */
	@Transactional
	public AuthResponse loginWithFirebase(FirebaseLoginRequest request) {
		FirebaseIdentity identity = firebaseVerifier.verify(request.getIdToken());
		if (identity.email() == null || identity.email().isBlank()) {
			throw ApiException.badRequest("The Firebase account has no email");
		}
		String email = identity.email().toLowerCase(Locale.ROOT);

		User user = repository.findByFirebaseUid(identity.uid())
				.orElseGet(() -> repository.findByEmail(email)
						.map(existing -> link(existing, identity))
						.orElseGet(() -> createFromFirebase(identity, email, request)));
		return issueToken(user);
	}

	private User link(User user, FirebaseIdentity identity) {
		if (user.getRole() != Role.ADOPTER) {
			throw ApiException.forbidden("Staff accounts sign in on the web with their username");
		}
		if (!identity.emailVerified()) {
			throw ApiException.conflict("This email already has an AdoptaPet account. Verify the email in Firebase to link it");
		}
		user.setFirebaseUid(identity.uid());
		return repository.save(user);
	}

	private User createFromFirebase(FirebaseIdentity identity, String email, FirebaseLoginRequest request) {
		if (isBlank(request.getFirstName()) || isBlank(request.getLastName())) {
			throw ApiException.badRequest("First and last name are required to create the account");
		}
		String username;
		if (!isBlank(request.getUsername())) {
			username = request.getUsername().toLowerCase(Locale.ROOT);
			if (repository.existsByUsername(username)) {
				throw ApiException.conflict("Username is already registered");
			}
		} else {
			username = availableUsername(email);
		}

		User user = new User();
		user.setUsername(username);
		user.setEmail(email);
		// Firebase keeps the real password; this random one only fills the column and cannot be used to sign in
		user.setPassword(passwordEncoder.encode(UUID.randomUUID().toString()));
		user.setRole(Role.ADOPTER);
		user.setActive(true);
		user.setFirstName(request.getFirstName().trim());
		user.setLastName(request.getLastName().trim());
		user.setFirebaseUid(identity.uid());
		return repository.save(user);
	}

	/** "ana.torres@mail.com" -> "ana.torres", or "ana.torres2", "ana.torres3"... if it is taken. */
	private String availableUsername(String email) {
		String base = email.substring(0, email.indexOf('@')).replaceAll("[^a-z0-9._-]", "");
		if (base.isEmpty()) {
			base = "adoptante";
		}
		base = base.substring(0, Math.min(base.length(), 40));
		String username = base;
		for (int i = 2; repository.existsByUsername(username); i++) {
			username = base + i;
		}
		return username;
	}

	private AuthResponse issueToken(User user) {
		if (!Boolean.TRUE.equals(user.getActive())) {
			throw ApiException.forbidden("Your account is disabled");
		}
		String token = jwtService.generateToken(user.getId(), user.getUsername(), user.getRole().name());
		return new AuthResponse(token, "Bearer", jwtService.getExpiration() / 1000, UserResponse.from(user));
	}

	private static boolean isBlank(String value) {
		return value == null || value.isBlank();
	}
}
