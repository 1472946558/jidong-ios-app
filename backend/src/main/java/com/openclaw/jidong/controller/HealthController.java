package com.openclaw.jidong.controller;

import com.openclaw.jidong.model.ApiPayloads.HealthPayload;
import com.openclaw.jidong.service.JidongService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class HealthController {
    private final JidongService service;

    public HealthController(JidongService service) {
        this.service = service;
    }

    @GetMapping("/health")
    public HealthPayload health() {
        return service.health();
    }
}
