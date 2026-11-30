/*
 * SPDX-FileCopyrightText: Copyright © 2026 WebGoat authors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

/**
 * Healthcheck del contenedor sin curl ni wget (Fase 5, Christian Sosa).
 *
 * <p>Consulta /WebGoat/actuator/health en el loopback del contenedor y termina con 0 solo si la
 * respuesta es 200 y contiene "UP". Se compila en una etapa aparte del Dockerfile, así la imagen
 * final no necesita herramientas de descarga.
 */
public final class HealthCheck {

  private HealthCheck() {}

  public static void main(String[] args) {
    String url = args.length > 0 ? args[0] : "http://127.0.0.1:8080/WebGoat/actuator/health";
    try {
      HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(3)).build();
      HttpRequest request =
          HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(5)).GET().build();
      HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
      boolean up = response.statusCode() == 200 && response.body().contains("\"UP\"");
      System.exit(up ? 0 : 1);
    } catch (Exception e) {
      System.exit(1);
    }
  }
}
