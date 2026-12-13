package com.adoptapet.adoptionservice.service;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Map;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.PathResource;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import com.adoptapet.shared.exception.ApiException;

/**
 * Private documents (DNI, proof of address, acts). They are only returned through the API after
 * a permission check; the folder is never exposed as static content.
 */
@Service
public class DocumentStorageService {

	private static final Map<String, String> ALLOWED_TYPES = Map.of(
			"application/pdf", ".pdf",
			"image/jpeg", ".jpg",
			"image/png", ".png");

	private final Path folder;

	public DocumentStorageService(@Value("${app.storage.documents}") String folder) {
		this.folder = Paths.get(folder).toAbsolutePath().normalize();
	}

	public String save(MultipartFile file, String prefix) {
		if (file == null || file.isEmpty()) {
			throw ApiException.badRequest("The file is required");
		}
		String extension = ALLOWED_TYPES.get(file.getContentType());
		if (extension == null) {
			throw ApiException.badRequest("Only PDF, JPG or PNG files are allowed");
		}
		if (!contentMatches(file, file.getContentType())) {
			throw ApiException.badRequest("The file content does not match its type");
		}

		String fileName = prefix + "_" + UUID.randomUUID() + extension;
		try (InputStream input = file.getInputStream()) {
			Files.createDirectories(folder);
			Files.copy(input, folder.resolve(fileName));
		} catch (IOException e) {
			throw new IllegalStateException("Could not save the document", e);
		}
		return fileName;
	}

	public String save(byte[] content, String fileName) {
		try {
			Files.createDirectories(folder);
			Files.write(folder.resolve(fileName), content);
		} catch (IOException e) {
			throw new IllegalStateException("Could not save the document", e);
		}
		return fileName;
	}

	public Resource load(String fileName) {
		if (fileName == null) {
			throw ApiException.notFound("Document not found");
		}
		Path file = folder.resolve(fileName).normalize();
		if (!file.startsWith(folder) || !Files.isRegularFile(file)) {
			throw ApiException.notFound("Document not found");
		}
		return new PathResource(file);
	}

	/** The Content-Type comes from the client: the first bytes tell what the file really is. */
	private static boolean contentMatches(MultipartFile file, String contentType) {
		byte[] head = new byte[12];
		int read;
		try (InputStream input = file.getInputStream()) {
			read = input.readNBytes(head, 0, head.length);
		} catch (IOException e) {
			return false;
		}
		return switch (contentType) {
			case "application/pdf" -> read >= 5 && head[0] == '%' && head[1] == 'P' && head[2] == 'D' && head[3] == 'F' && head[4] == '-';
			case "image/jpeg" -> read >= 3 && (head[0] & 0xFF) == 0xFF && (head[1] & 0xFF) == 0xD8 && (head[2] & 0xFF) == 0xFF;
			case "image/png" -> read >= 8 && (head[0] & 0xFF) == 0x89 && head[1] == 'P' && head[2] == 'N' && head[3] == 'G';
			case "image/webp" -> read >= 12 && head[0] == 'R' && head[1] == 'I' && head[2] == 'F' && head[3] == 'F'
					&& head[8] == 'W' && head[9] == 'E' && head[10] == 'B' && head[11] == 'P';
			default -> false;
		};
	}
}
