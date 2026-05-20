package com.openclaw.jidong.config;

import java.util.Arrays;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class CorsConfig implements WebMvcConfigurer {
    @Value("${app.cors-origin:*}")
    private String corsOrigin;

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        var allowedOrigins = Arrays.stream(corsOrigin.split(","))
            .map(String::trim)
            .toArray(String[]::new);
        registry.addMapping("/**")
            .allowedOriginPatterns(allowedOrigins)
            .allowedMethods("GET", "POST", "PUT", "PATCH", "OPTIONS")
            .allowedHeaders("*");
    }
}
