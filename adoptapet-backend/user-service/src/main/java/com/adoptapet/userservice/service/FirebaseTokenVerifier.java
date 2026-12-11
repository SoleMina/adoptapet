package com.adoptapet.userservice.service;

import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;

import com.adoptapet.shared.exception.ApiException;

/**
 * Verifies Firebase Auth ID tokens without the Admin SDK: RS256 signature with Google's public keys,
 * issuer https://securetoken.google.com/{projectId}, audience {projectId} and expiration.
 * Only the project id is needed (FIREBASE_PROJECT_ID); no service account key.
 */
@Component
public class FirebaseTokenVerifier {

	private static final String JWK_SET_URI =
			"https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

	private final String projectId;
	private JwtDecoder decoder;

	public FirebaseTokenVerifier(@Value("${firebase.project-id:}") String projectId) {
		this.projectId = projectId == null ? "" : projectId.trim();
	}

	public record FirebaseIdentity(String uid, String email, boolean emailVerified) {
	}

	public FirebaseIdentity verify(String idToken) {
		if (projectId.isEmpty()) {
			throw ApiException.badRequest("Firebase sign-in is not configured on the server (FIREBASE_PROJECT_ID)");
		}
		Jwt jwt;
		try {
			jwt = decoder().decode(idToken);
		} catch (JwtException e) {
			throw ApiException.unauthorized("Invalid or expired Firebase token");
		}
		String uid = jwt.getSubject();
		if (uid == null || uid.isBlank()) {
			throw ApiException.unauthorized("Invalid Firebase token");
		}
		return new FirebaseIdentity(uid, jwt.getClaimAsString("email"), Boolean.TRUE.equals(jwt.getClaimAsBoolean("email_verified")));
	}

	private synchronized JwtDecoder decoder() {
		if (decoder == null) {
			NimbusJwtDecoder nimbus = NimbusJwtDecoder.withJwkSetUri(JWK_SET_URI).jwsAlgorithm(SignatureAlgorithm.RS256).build();
			nimbus.setJwtValidator(new DelegatingOAuth2TokenValidator<>(
					JwtValidators.createDefaultWithIssuer("https://securetoken.google.com/" + projectId),
					new JwtClaimValidator<List<String>>(JwtClaimNames.AUD, aud -> aud != null && aud.contains(projectId))));
			decoder = nimbus;
		}
		return decoder;
	}
}
