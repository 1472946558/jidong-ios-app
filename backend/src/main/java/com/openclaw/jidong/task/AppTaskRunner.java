package com.openclaw.jidong.task;

import com.openclaw.jidong.service.JidongService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.stereotype.Component;

@Component
public class AppTaskRunner implements ApplicationRunner {
    private final JidongService service;
    private final ConfigurableApplicationContext context;

    @Value("${app.task:}")
    private String task;

    @Value("${app.demo-seed-enabled:false}")
    private boolean demoSeedEnabled;

    public AppTaskRunner(JidongService service, ConfigurableApplicationContext context) {
        this.service = service;
        this.context = context;
    }

    @Override
    public void run(ApplicationArguments args) {
        if (task == null || task.isBlank()) {
            if (demoSeedEnabled) {
                service.ensureDemoSeed();
            }
            return;
        }

        if ("reset-demo".equals(task)) {
            service.resetDemoData(demoSeedEnabled);
            exit(0);
            return;
        }

        if ("seed-demo".equals(task)) {
            service.ensureDemoSeed();
            exit(0);
            return;
        }

        exit(1);
    }

    private void exit(int code) {
        int exitCode = SpringApplication.exit(context, () -> code);
        System.exit(exitCode);
    }
}
