package com.thang.chargeops.infra.mcp;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Keeps one row per owner: the time of the latest successful authenticated MCP initialize.
 * MCP runs STATELESS, so this is evidence the owner connected, not a live session.
 */
@Component
public class OwnerMcpConnectionStore {

    private final JdbcTemplate jdbc;

    public OwnerMcpConnectionStore(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public void recordInitialize(UUID ownerProfileId) {
        jdbc.update("""
                INSERT INTO owner_mcp_connection (owner_profile_id, last_initialized_at)
                VALUES (?, now())
                ON CONFLICT (owner_profile_id) DO UPDATE SET last_initialized_at = EXCLUDED.last_initialized_at
                """, ownerProfileId);
    }

    public Optional<java.time.Instant> lastInitializedAt(UUID ownerProfileId) {
        List<java.time.Instant> rows = jdbc.query(
                "SELECT last_initialized_at FROM owner_mcp_connection WHERE owner_profile_id = ?",
                (rs, rowNum) -> rs.getObject(1, OffsetDateTime.class).toInstant(), ownerProfileId);
        return rows.stream().findFirst();
    }
}
