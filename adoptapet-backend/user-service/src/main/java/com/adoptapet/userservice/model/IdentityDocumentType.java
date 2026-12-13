package com.adoptapet.userservice.model;

/** Identity document of a person: DNI for Peruvians, carné de extranjería or passport for foreigners. */
public enum IdentityDocumentType {
	/** Peruvian DNI: 8 digits. */
	DNI,
	/** Carné de extranjería: 9 to 12 digits. */
	CE,
	/** Passport: 6 to 12 letters or digits. */
	PASSPORT
}
