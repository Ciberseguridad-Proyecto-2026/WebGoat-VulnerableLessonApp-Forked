/*
 * SPDX-FileCopyrightText: Copyright © 2026 WebGoat authors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
package org.owasp.webgoat.container;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import javax.sql.DataSource;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** DEMO DE LA DEFENSA: SQL injection introducida a proposito. NO MERGEAR. */
@RestController
public class DemoGateSast {
  private final DataSource dataSource;

  public DemoGateSast(DataSource dataSource) {
    this.dataSource = dataSource;
  }

  @GetMapping("/demo/users")
  public String findUser(@RequestParam String name) throws SQLException {
    try (Connection connection = dataSource.getConnection();
        Statement statement = connection.createStatement()) {
      ResultSet rs = statement.executeQuery("SELECT * FROM users WHERE name = '" + name + "'");
      return rs.next() ? rs.getString(1) : "";
    }
  }
}