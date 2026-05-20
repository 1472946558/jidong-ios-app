package com.openclaw.jidong.controller;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.core.io.UrlResource;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/media")
public class MediaController {
    @Value("${app.avatar-storage-dir:./storage/avatars}")
    private String avatarStorageDir;

    @GetMapping("/avatars/{filename:.+}")
    public ResponseEntity<Resource> avatar(@PathVariable String filename) throws IOException {
        Path baseDir = Paths.get(avatarStorageDir).toAbsolutePath().normalize();
        Path filePath = baseDir.resolve(filename).normalize();
        if (!filePath.startsWith(baseDir) || !Files.exists(filePath) || !Files.isRegularFile(filePath)) {
            throw new ApiException(404, "AVATAR_NOT_FOUND", "头像不存在。");
        }

        Resource resource = new UrlResource(filePath.toUri());
        String mediaType = Files.probeContentType(filePath);
        MediaType contentType = mediaType == null ? MediaType.APPLICATION_OCTET_STREAM : MediaType.parseMediaType(mediaType);
        return ResponseEntity.ok()
            .contentType(contentType)
            .body(resource);
    }
}
