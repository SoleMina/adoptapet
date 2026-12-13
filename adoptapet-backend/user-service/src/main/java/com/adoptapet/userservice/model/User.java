package com.adoptapet.userservice.model;

import java.time.LocalDate;
import java.time.LocalDateTime;

import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Data;

/**
 * Replaces Usuario / Adoptante / Trabajador from the monolith: one table, the role tells them apart.
 */
@Entity
@Table(name = "users")
@Data
public class User {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@Column(nullable = false, unique = true, length = 50)
	private String username;

	@Column(nullable = false, unique = true, length = 150)
	private String email;

	@Column(nullable = false)
	private String password;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 20)
	private Role role;

	@Column(nullable = false)
	private Boolean active = true;

	@Column(length = 100)
	private String firstName;

	@Column(length = 100)
	private String lastName;

	/** DNI, CE or PASSPORT. Null in rows created before it existed: they are DNI. */
	@Enumerated(EnumType.STRING)
	@Column(length = 20)
	private IdentityDocumentType documentType;

	/** Number of the identity document (DNI, CE or passport). */
	@Column(unique = true, length = 12)
	private String dni;

	private LocalDate birthDate;

	@Column(length = 20)
	private String phone;

	@Column(length = 250)
	private String address;

	@CreationTimestamp
	@Column(updatable = false)
	private LocalDateTime createdAt;

	@UpdateTimestamp
	private LocalDateTime updatedAt;

	/** Firebase Auth uid of adopters who sign in from the iOS app (null for web-only accounts). */
	@Column(unique = true, length = 128)
	private String firebaseUid;

	/** Why the account was deactivated; cleared when it is activated again. */
	@Column(length = 500)
	private String deactivationReason;
}
