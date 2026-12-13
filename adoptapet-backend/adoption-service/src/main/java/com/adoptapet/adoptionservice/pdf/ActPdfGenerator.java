package com.adoptapet.adoptionservice.pdf;

import java.io.IOException;
import java.time.Clock;
import java.time.LocalDate;

import org.springframework.stereotype.Component;

import com.adoptapet.adoptionservice.client.PetInfo;
import com.adoptapet.adoptionservice.client.UserInfo;
import com.adoptapet.adoptionservice.model.AdoptionApplication;
import com.adoptapet.adoptionservice.model.DeliveryAppointment;

import lombok.RequiredArgsConstructor;

/** Adoption act that the adopter and the responsible worker sign on delivery day. */
@Component
@RequiredArgsConstructor
public class ActPdfGenerator {

	private static final String COMMITMENT = "El adoptante declara asumir la plena responsabilidad del cuidado, la "
			+ "alimentación, la salud y el bienestar de la mascota adoptada, y se compromete a brindarle un hogar "
			+ "seguro y adecuado.";

	private final Clock clock;

	public byte[] generate(AdoptionApplication application, DeliveryAppointment appointment, UserInfo adopter,
			PetInfo pet, UserInfo worker) throws IOException {

		try (PdfWriter pdf = new PdfWriter("Acta de adopción")) {
			pdf.header("ACTA DE ADOPCIÓN",
					"Solicitud N.° " + application.getId() + " - generada el " + PdfTexts.date(LocalDate.now(clock)));

			pdf.section("Adoptante");
			pdf.field("Nombre", adopter.getFullName());
			pdf.field(adopter.getDocumentLabel(), adopter.getDni());
			pdf.field("Teléfono", adopter.getPhone());
			pdf.field("Correo", adopter.getEmail());
			pdf.field("Dirección", adopter.getAddress());
			pdf.space(8);

			pdf.section("Mascota");
			pdf.field("Nombre", pet.getName());
			pdf.field("Especie", pet.getSpecies());
			pdf.field("Raza", pet.getBreed());
			pdf.field("Sexo", PdfTexts.sex(pet.getSex()));
			pdf.field("Edad", PdfTexts.age(pet.getAgeYears(), pet.getAgeMonths()));
			pdf.field("Estado de salud", PdfTexts.healthStatus(pet.getHealthStatus(), pet.getSex()));
			pdf.space(8);

			pdf.section("Formulario de adopción");
			pdf.field("Motivo de adopción", application.getAdoptionReason());
			pdf.field("Tipo de vivienda", application.getHousingType());
			pdf.field("Experiencia con mascotas", application.getPetExperience());
			pdf.field("Otras mascotas", application.getOtherPets());
			pdf.field("Personas en el hogar", application.getHouseholdSize());
			pdf.field("Comentarios", application.getComments());
			pdf.space(8);

			pdf.section("Entrega");
			pdf.field("Fecha", PdfTexts.date(appointment.getDeliveryDate()));
			pdf.field("Horario", appointment.getStartTime() + " - " + appointment.getEndTime());
			pdf.space(8);

			pdf.section("Trabajador responsable");
			pdf.field("Nombre", worker.getFullName());
			pdf.field(worker.getDocumentLabel(), worker.getDni());
			pdf.field("Correo", worker.getEmail());
			pdf.space(8);

			pdf.section("Compromiso");
			pdf.paragraph(COMMITMENT);

			pdf.signatures("Firma del adoptante", "Firma del trabajador responsable");
			return pdf.toBytes();
		}
	}
}
