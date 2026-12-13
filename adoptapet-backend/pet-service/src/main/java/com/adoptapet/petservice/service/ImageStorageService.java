package com.adoptapet.petservice.service;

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

import lombok.extern.slf4j.Slf4j;

/** Stores pet photos on disk. Files get a random name, never the name sent by the client. */
@Slf4j
@Service
public class ImageStorageService {

	private static final Map<String, String> ALLOWED_TYPES = Map.of(
			"image/jpeg", ".jpg",
			"image/png", ".png",
			"image/webp", ".webp");

	private final Path folder;

	public ImageStorageService(@Value("${app.storage.pet-images}") String folder) {
		this.folder = Paths.get(folder).toAbsolutePath().normalize();
	}

	public String save(MultipartFile file) {
		String extension = ALLOWED_TYPES.get(file.getContentType());
		if (extension == null) {
			throw ApiException.badRequest("Only JPG, PNG or WEBP images are allowed");
		}
		if (!contentMatches(file, file.getContentType())) {
			throw ApiException.badRequest("The file content does not match its type");
		}

		String fileName = UUID.randomUUID() + extension;
		try (InputStream input = file.getInputStream()) {
			Files.createDirectories(folder);
			Files.copy(input, folder.resolve(fileName));
		} catch (IOException e) {
			throw new IllegalStateException("Could not save the image", e);
		}
		return fileName;
	}

	public Resource load(String fileName) {
		Path file = folder.resolve(fileName).normalize();
		if (!file.startsWith(folder) || !Files.isRegularFile(file)) {
			throw ApiException.notFound("Image not found");
		}
		return new PathResource(file);
	}

	public void delete(String fileName) {
		if (fileName == null) {
			return;
		}
		try {
			Files.deleteIfExists(folder.resolve(fileName).normalize());
		} catch (IOException e) {
			log.warn("Could not delete old image {}", fileName, e);
		}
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
