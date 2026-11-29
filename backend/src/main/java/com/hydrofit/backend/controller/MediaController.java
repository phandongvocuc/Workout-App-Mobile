package com.hydrofit.backend.controller;

import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Serves local laptop image files (e.g. D:\images\push_up.gif or assets/gifs/push_up.gif)
 * and uploaded images over HTTP so Android emulators and physical Android devices can render them.
 */
@RestController
@RequestMapping("/api/media")
public class MediaController {

    private static final List<String> ALLOWED_EXTENSIONS = List.of(
            ".gif", ".png", ".jpg", ".jpeg", ".webp", ".bmp"
    );

    @GetMapping("/local")
    public ResponseEntity<?> getLocalImage(@RequestParam("path") String rawPath) {
        if (rawPath == null || rawPath.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Missing image path."));
        }

        String cleaned = rawPath.trim();
        if (cleaned.startsWith("file:///")) {
            cleaned = cleaned.substring("file:///".length());
        } else if (cleaned.startsWith("file://")) {
            cleaned = cleaned.substring("file://".length());
        }

        // Reject anything that isn't an image file extension
        String lower = cleaned.toLowerCase(Locale.ROOT);
        boolean allowed = ALLOWED_EXTENSIONS.stream().anyMatch(lower::endsWith);
        if (!allowed) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "Only image files (.gif, .png, .jpg, .jpeg, .webp, .bmp) are allowed."));
        }

        Path resolved = resolveCandidatePath(cleaned);
        if (resolved == null || !Files.exists(resolved) || !Files.isRegularFile(resolved)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", "Local image file not found: " + rawPath));
        }

        return serveFile(resolved);
    }

    @GetMapping("/uploads/{filename:.+}")
    public ResponseEntity<?> getUploadedImage(@PathVariable String filename) {
        if (filename.contains("..") || filename.contains("/") || filename.contains("\\")) {
            return ResponseEntity.badRequest().body(Map.of("message", "Invalid filename."));
        }
        Path uploadPath = Paths.get("uploads", "exercises").resolve(filename).toAbsolutePath().normalize();
        if (!Files.exists(uploadPath) || !Files.isRegularFile(uploadPath)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", "Uploaded image not found."));
        }
        return serveFile(uploadPath);
    }

    private Path resolveCandidatePath(String cleaned) {
        try {
            Path direct = Paths.get(cleaned);
            if (direct.isAbsolute() && Files.exists(direct)) {
                return direct.normalize();
            }

            // Try relative to current working directory (backend/ or project root)
            Path cwd = Paths.get("").toAbsolutePath().normalize();
            List<Path> candidates = List.of(
                    cwd.resolve(cleaned).normalize(),
                    cwd.resolve("..").resolve(cleaned).normalize(),
                    cwd.resolve("assets").resolve("gifs").resolve(direct.getFileName().toString()).normalize(),
                    cwd.resolve("..").resolve("assets").resolve("gifs").resolve(direct.getFileName().toString()).normalize()
            );

            for (Path candidate : candidates) {
                if (Files.exists(candidate) && Files.isRegularFile(candidate)) {
                    return candidate;
                }
            }
        } catch (Exception ignored) {
            return null;
        }
        return null;
    }

    private ResponseEntity<Resource> serveFile(Path path) {
        MediaType mediaType = detectMediaType(path.getFileName().toString());
        Resource resource = new FileSystemResource(path);
        return ResponseEntity.ok()
                .contentType(mediaType)
                .cacheControl(CacheControl.noCache())
                .body(resource);
    }

    private MediaType detectMediaType(String filename) {
        String lower = filename.toLowerCase(Locale.ROOT);
        if (lower.endsWith(".gif")) return MediaType.IMAGE_GIF;
        if (lower.endsWith(".png")) return MediaType.IMAGE_PNG;
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return MediaType.IMAGE_JPEG;
        if (lower.endsWith(".webp")) return MediaType.parseMediaType("image/webp");
        if (lower.endsWith(".bmp")) return MediaType.parseMediaType("image/bmp");
        return MediaType.APPLICATION_OCTET_STREAM;
    }
}
