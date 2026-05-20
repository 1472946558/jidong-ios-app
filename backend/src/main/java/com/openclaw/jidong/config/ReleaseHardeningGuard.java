package com.openclaw.jidong.config;

import java.util.Locale;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class ReleaseHardeningGuard {
    public ReleaseHardeningGuard(
        @Value("${app.environment:local}") String environment,
        @Value("${app.cors-origin:*}") String corsOrigin,
        @Value("${app.demo-seed-enabled:false}") boolean demoSeedEnabled,
        @Value("${app.auth-code-debug-response-enabled:false}") boolean authCodeDebugResponseEnabled,
        @Value("${app.universal-login-code:}") String universalLoginCode
    ) {
        String normalizedEnvironment = environment == null ? "local" : environment.trim().toLowerCase(Locale.ROOT);
        boolean releaseLike = "preprod".equals(normalizedEnvironment)
            || "staging".equals(normalizedEnvironment)
            || "production".equals(normalizedEnvironment);
        if (!releaseLike) {
            return;
        }

        require(!demoSeedEnabled, "Release-like environment must not enable demo seed data.");
        require(!authCodeDebugResponseEnabled, "Release-like environment must not expose debug verification codes.");
        require(universalLoginCode == null || universalLoginCode.trim().isEmpty(), "Release-like environment must not keep a universal login code.");
        require(corsOrigin != null && !corsOrigin.isBlank() && !"*".equals(corsOrigin.trim()), "Release-like environment must pin CORS origins.");
    }

    private void require(boolean condition, String message) {
        if (!condition) {
            throw new IllegalStateException(message);
        }
    }
}
