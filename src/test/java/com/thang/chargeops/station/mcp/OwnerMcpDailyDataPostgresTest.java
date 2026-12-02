package com.thang.chargeops.station.mcp;

import com.thang.chargeops.profile.support.CurrentProfileProvider;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

@Testcontainers
class OwnerMcpDailyDataPostgresTest {
    private static final OffsetDateTime START = OffsetDateTime.parse("2026-12-02T00:00:00+07:00");

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer(
            DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"));

    @Test
    void reportsByVietnamDateWithZeroStationsPaginationAndOwnerIsolation() {
        var source = new DriverManagerDataSource(POSTGRES.getJdbcUrl(), POSTGRES.getUsername(), POSTGRES.getPassword());
        Flyway.configure().dataSource(source).load().migrate();
        var jdbc = new JdbcTemplate(source);
        UUID owner = profile(jdbc);
        UUID otherOwner = profile(jdbc);
        UUID station = station(jdbc, owner, "ST-A");
        station(jdbc, owner, "ST-B");
        UUID otherStation = station(jdbc, otherOwner, "ST-C");
        UUID deleted = station(jdbc, owner, "ST-D");
        jdbc.update("update stations set deleted_at = now() where id = ?", deleted);
        UUID connector = connector(jdbc, station);

        booking(jdbc, otherOwner, connector, START.minusHours(2), "CANCELLED");
        booking(jdbc, otherOwner, connector, START, "CONFIRMED");
        booking(jdbc, otherOwner, connector, START.plusHours(12), "CONFIRMED");
        booking(jdbc, otherOwner, connector, START.plusDays(1), "CANCELLED");
        booking(jdbc, owner, connector(jdbc, otherStation), START, "CANCELLED");
        booking(jdbc, owner, connector(jdbc, deleted), START, "CANCELLED");
        UUID deletedConnector = connector(jdbc, station);
        jdbc.update("update connectors set deleted_at = now() where id = ?", deletedConnector);
        booking(jdbc, otherOwner, deletedConnector, START, "CANCELLED");
        UUID connectorOnDeletedPoint = connector(jdbc, station);
        jdbc.update("update charge_points set deleted_at = now() where id = (select charge_point_id from connectors where id = ?)",
                connectorOnDeletedPoint);
        booking(jdbc, otherOwner, connectorOnDeletedPoint, START, "CANCELLED");

        ticket(jdbc, otherOwner, station, "0001", START.minusSeconds(1));
        ticket(jdbc, otherOwner, station, "0002", START);
        ticket(jdbc, otherOwner, station, "0003", START.plusHours(1));
        ticket(jdbc, otherOwner, station, "0004", START.plusDays(1));
        ticket(jdbc, owner, otherStation, "0005", START);
        ticket(jdbc, owner, deleted, "0006", START);
        ticket(jdbc, owner, null, "0007", START);

        var profiles = mock(CurrentProfileProvider.class);
        when(profiles.requireProfileId()).thenReturn(owner);
        Clock clock = Clock.fixed(Instant.parse("2026-12-01T18:00:00Z"), ZoneOffset.UTC);
        var data = new OwnerMcpDailyData(JdbcClient.create(source), profiles, clock);

        var report = data.dailyReport(null, null, 1, 1);
        assertThat(report.date()).isEqualTo(LocalDate.of(2026, 12, 2));
        assertThat(report.timezone()).isEqualTo("Asia/Ho_Chi_Minh");
        assertThat(report.nextPage()).isEqualTo(2);
        assertThat(report.items()).singleElement().satisfies(item -> {
            assertThat(item.stationCode()).isEqualTo("ST-A");
            assertThat(item.bookingsScheduled()).isEqualTo(2);
            assertThat(item.bookingsByStatus()).containsEntry("CONFIRMED", 2L).containsEntry("CANCELLED", 0L);
            assertThat(item.ticketsCreated()).isEqualTo(2);
            assertThat(item.ticketsByStatus()).containsEntry("OPEN", 2L).containsEntry("CLOSED", 0L);
        });
        var second = data.dailyReport(null, null, 2, 1);
        assertThat(second.hasMore()).isFalse();
        assertThat(second.items()).singleElement().satisfies(item -> {
            assertThat(item.stationCode()).isEqualTo("ST-B");
            assertThat(item.bookingsScheduled()).isZero();
            assertThat(item.ticketsCreated()).isZero();
        });
        assertThat(data.dailyReport(null, "ST-C", 1, 20).items()).isEmpty();

        var tickets = data.supportTickets(null, "st-a", 1, 1);
        assertThat(tickets.nextPage()).isEqualTo(2);
        assertThat(tickets.items()).singleElement().satisfies(item -> {
            assertThat(item.ticketCode()).isEqualTo("TKT-20261202-0003");
            assertThat(item.createdAt()).isEqualTo(START.plusHours(1).toInstant());
        });
        assertThat(data.supportTickets(null, null, 2, 1).items())
                .extracting(OwnerMcpDailyData.SupportTicketItem::ticketCode).containsExactly("TKT-20261202-0002");
        assertThat(data.supportTickets(START.toLocalDate().plusDays(1), null, 1, 20).items())
                .extracting(OwnerMcpDailyData.SupportTicketItem::ticketCode).containsExactly("TKT-20261202-0004");
    }

    private static UUID profile(JdbcTemplate jdbc) {
        UUID id = UUID.randomUUID();
        jdbc.update("insert into user_profile(id, keycloak_id, email, display_name, status) values (?, ?, ?, 'Test', 'ACTIVE')",
                id, id.toString(), id + "@example.test");
        return id;
    }

    private static UUID station(JdbcTemplate jdbc, UUID owner, String code) {
        return jdbc.queryForObject("""
                insert into stations(owner_id, station_code, name, address_line, contact_phone, status)
                values (?, ?, ?, 'Address', '0123456789', 'ACTIVE') returning id
                """, UUID.class, owner, code, code);
    }

    private static UUID connector(JdbcTemplate jdbc, UUID station) {
        UUID point = jdbc.queryForObject("""
                insert into charge_points(station_id, charge_point_code, provisioning_status, operational_status)
                values (?, ?, 'ACTIVE', 'AVAILABLE') returning id
                """, UUID.class, station, UUID.randomUUID().toString());
        return jdbc.queryForObject("""
                insert into connectors(charge_point_id, connector_code, connector_type, power_kw, charger_type, runtime_status)
                values (?, ?, 'CCS2', 60, 'DC', 'AVAILABLE') returning id
                """, UUID.class, point, UUID.randomUUID().toString());
    }

    private static void booking(JdbcTemplate jdbc, UUID driver, UUID connector, OffsetDateTime start, String status) {
        jdbc.update("""
                insert into bookings(driver_id, connector_id, booking_code, start_at, end_at, status,
                    total_amount, station_name_snapshot, station_address_snapshot, charge_point_code_snapshot,
                    connector_code_snapshot, policy_version)
                values (?, ?, ?, ?, ?, ?, 10000, 'Station', 'Address', 'CP', 'CON', 'booking-v4.9')
                """, driver, connector, "BK-" + UUID.randomUUID().toString().substring(0, 8),
                start, start.plusHours(1), status);
    }

    private static void ticket(JdbcTemplate jdbc, UUID reporter, UUID station, String suffix, OffsetDateTime createdAt) {
        jdbc.update("""
                insert into support_tickets(ticket_code, category, reporter_id, station_id, subject, description, created_at)
                values (?, 'OTHER', ?, ?, 'Support', 'Test fixture', ?)
                """, "TKT-20261202-" + suffix, reporter, station, createdAt);
    }
}
