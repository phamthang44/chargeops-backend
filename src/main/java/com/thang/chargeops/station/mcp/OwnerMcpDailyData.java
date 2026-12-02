package com.thang.chargeops.station.mcp;

import com.thang.chargeops.common.constant.SystemConstant;
import com.thang.chargeops.common.enums.BookingStatus;
import com.thang.chargeops.profile.support.CurrentProfileProvider;
import com.thang.chargeops.support.model.TicketStatus;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Service
@Transactional(readOnly = true)
public class OwnerMcpDailyData {
    private static final ZoneId ZONE = ZoneId.of(SystemConstant.SYSTEM_REGION_TIMEZONE);

    private final JdbcClient jdbc;
    private final CurrentProfileProvider profiles;
    private final Clock clock;

    public OwnerMcpDailyData(JdbcClient jdbc, CurrentProfileProvider profiles, Clock clock) {
        this.jdbc = jdbc;
        this.profiles = profiles;
        this.clock = clock;
    }

    public DailyStationReport dailyReport(LocalDate date, String stationCode, int page, int size) {
        Day day = day(date);
        var rows = scopedQuery("""
                with station_page as (
                    select s.id, s.station_code, s.name from stations s
                    where s.owner_id = :ownerId and s.deleted_at is null
                      and (:stationCode = '' or upper(s.station_code) = :stationCode)
                    order by s.station_code limit :limit offset :offset
                ), counts as (
                    select s.id as station_id, 'BOOKING' as kind, b.status, count(*) as total
                    from station_page s
                    join charge_points cp on cp.station_id = s.id and cp.deleted_at is null
                    join connectors c on c.charge_point_id = cp.id and c.deleted_at is null
                    join bookings b on b.connector_id = c.id
                    where b.start_at >= :from and b.start_at < :to
                    group by s.id, b.status
                    union all
                    select s.id, 'TICKET', t.status, count(*)
                    from station_page s join support_tickets t on t.station_id = s.id
                    where t.created_at >= :from and t.created_at < :to
                    group by s.id, t.status
                )
                select s.station_code, s.name, c.kind, c.status, c.total
                from station_page s left join counts c on c.station_id = s.id
                order by s.station_code
                """, day, stationCode, page, size)
                .query((rs, row) -> new CountRow(rs.getString("station_code"), rs.getString("name"),
                        rs.getString("kind"), rs.getString("status"), rs.getLong("total"))).list();

        Map<String, StationCounts> stations = new LinkedHashMap<>();
        for (CountRow row : rows) {
            StationCounts counts = stations.computeIfAbsent(row.stationCode(),
                    code -> new StationCounts(code, row.stationName()));
            if ("BOOKING".equals(row.kind())) counts.bookings.put(row.status(), row.total());
            if ("TICKET".equals(row.kind())) counts.tickets.put(row.status(), row.total());
        }
        List<DailyStation> items = stations.values().stream().limit(size).map(StationCounts::snapshot).toList();
        int next = stations.size() > size ? page + 1 : 0;
        return new DailyStationReport(day.generatedAt(), day.date(), ZONE.getId(), page, next > 0, next, items);
    }

    public SupportTicketList supportTickets(LocalDate date, String stationCode, int page, int size) {
        Day day = day(date);
        List<SupportTicketItem> rows = scopedQuery("""
                select t.ticket_code, s.station_code, s.name, t.status, t.category, t.priority, t.created_at
                from support_tickets t join stations s on s.id = t.station_id
                where s.owner_id = :ownerId and s.deleted_at is null
                  and (:stationCode = '' or upper(s.station_code) = :stationCode)
                  and t.created_at >= :from and t.created_at < :to
                order by t.created_at desc, t.ticket_code desc limit :limit offset :offset
                """, day, stationCode, page, size)
                .query((rs, row) -> new SupportTicketItem(rs.getString("ticket_code"),
                        rs.getString("station_code"), rs.getString("name"), rs.getString("status"),
                        rs.getString("category"), rs.getString("priority"),
                        rs.getObject("created_at", OffsetDateTime.class).toInstant())).list();
        int next = rows.size() > size ? page + 1 : 0;
        return new SupportTicketList(day.generatedAt(), day.date(), ZONE.getId(), page, next > 0, next,
                rows.stream().limit(size).toList());
    }

    private JdbcClient.StatementSpec scopedQuery(String sql, Day day, String stationCode, int page, int size) {
        return jdbc.sql(sql)
                .param("ownerId", profiles.requireProfileId())
                .param("stationCode", stationCode == null ? "" : stationCode.toUpperCase(Locale.ROOT))
                .param("from", day.date().atStartOfDay(ZONE).toOffsetDateTime())
                .param("to", day.date().plusDays(1).atStartOfDay(ZONE).toOffsetDateTime())
                .param("limit", size + 1).param("offset", (long) (page - 1) * size);
    }

    private Day day(LocalDate requestedDate) {
        Instant now = clock.instant();
        return new Day(now, requestedDate == null ? now.atZone(ZONE).toLocalDate() : requestedDate);
    }

    private static Map<String, Long> zeroCounts(Enum<?>[] statuses) {
        Map<String, Long> counts = new LinkedHashMap<>();
        for (Enum<?> status : statuses) counts.put(status.name(), 0L);
        return counts;
    }

    private record Day(Instant generatedAt, LocalDate date) {}

    private record CountRow(String stationCode, String stationName, String kind, String status, long total) {}

    private static final class StationCounts {
        private final String code;
        private final String name;
        private final Map<String, Long> bookings = zeroCounts(BookingStatus.values());
        private final Map<String, Long> tickets = zeroCounts(TicketStatus.values());

        private StationCounts(String code, String name) {
            this.code = code;
            this.name = name;
        }

        private DailyStation snapshot() {
            return new DailyStation(code, name, bookings.values().stream().mapToLong(Long::longValue).sum(),
                    Map.copyOf(bookings), tickets.values().stream().mapToLong(Long::longValue).sum(),
                    Map.copyOf(tickets));
        }
    }

    public record DailyStationReport(Instant generatedAt, LocalDate date, String timezone, int page,
                                     boolean hasMore, int nextPage, List<DailyStation> items) {}

    public record DailyStation(String stationCode, String stationName, long bookingsScheduled,
                               Map<String, Long> bookingsByStatus, long ticketsCreated,
                               Map<String, Long> ticketsByStatus) {}

    public record SupportTicketList(Instant generatedAt, LocalDate date, String timezone, int page,
                                     boolean hasMore, int nextPage, List<SupportTicketItem> items) {}

    public record SupportTicketItem(String ticketCode, String stationCode, String stationName, String status,
                                     String category, String priority, Instant createdAt) {}
}
